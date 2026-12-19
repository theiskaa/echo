import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct TransferQueueTests {
  private static func drop(_ name: String, purpose: FilePurpose = .dropped) -> FileDrop {
    FileDrop(files: [URL(filePath: "/d/\(name)")], x: 1, y: 2, purpose: purpose)
  }

  // A queue with a session serving and a.txt under way, 1,000 bytes of it to send.
  private static func sending() -> (TransferQueue, TransferReport) {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    _ = queue.add(drop("a.txt"))
    var shown = queue.next()?.report ?? TransferReport(name: "", count: 0, stage: .reading)
    shown.stage = .sending(sent: 0, of: 1_000)
    shown = queue.show(shown)
    return (queue, shown)
  }

  // How a job kept for the next session ends instead; nil when it waits.
  private static func end(of kept: TransferQueue.Kept) -> FileEnd? {
    guard case .ends(let end) = kept else {
      return nil
    }
    return end
  }

  @Test("a card of the drop under way made as a paste is dropped, though told after the drop's end, never follows it")
  func staleCardNeverFollows() {
    var (queue, shown) = Self.sending()
    _ = queue.add(Self.drop("b.png", purpose: .pastedPicture))
    let stale = queue.droppedPastes().current
    shown.stage = .ended(.landed(FileLanding(outcome: .dropped, name: "a.txt")))
    let ended = queue.show(shown)
    #expect(ended.follows(0))
    #expect(stale?.follows(ended.order) == false)
    #expect(stale?.follows(0) == true)
  }

  @Test(
    "a drop waits for a session, and a paste made while none serves, or anything once the visit is over, isn't taken"
  )
  func taken() {
    var queue = TransferQueue()
    #expect(queue.add(Self.drop("a.txt")) != nil)
    #expect(queue.add(Self.drop("b.png", purpose: .pastedPicture)) == nil)
    _ = queue.serve(wake: {})
    #expect(queue.add(Self.drop("b.png", purpose: .pastedPicture)) != nil)
    #expect(queue.closed().count == 2)
    #expect(queue.add(Self.drop("c.txt")) == nil)
  }

  @Test("the card under way says how many wait behind it, as each joins")
  func waitingBehind() {
    var (queue, _) = Self.sending()
    #expect(queue.add(Self.drop("b.txt"))?.current?.waiting == 1)
    #expect(queue.add(Self.drop("c.txt"))?.current?.waiting == 2)
  }

  @Test("progress is told a whole percent at a time, never back, and always at the last byte")
  func progress() {
    var (queue, _) = Self.sending()
    #expect(queue.sent(5, of: 1_000) == nil)
    #expect(queue.sent(10, of: 1_000)?.stage == .sending(sent: 10, of: 1_000))
    #expect(queue.sent(4, of: 1_000) == nil)
    #expect(queue.sent(995, of: 1_000)?.stage == .sending(sent: 995, of: 1_000))
    #expect(queue.sent(1_000, of: 1_000)?.stage == .sending(sent: 1_000, of: 1_000))
    #expect(queue.handed == 1_000)
  }

  @Test("a cancel reaches the sender once, and changes nothing once every byte is handed over")
  func cancels() {
    var (queue, _) = Self.sending()
    let told = Recorder<Bool>()
    #expect(!queue.cancelling { told.record(true) })
    guard case .underWay(let cancel) = queue.cancelled() else {
      Issue.record("not cancelled as under way")
      return
    }
    cancel?()
    #expect(told.all == [true] && queue.isCancelled)
    guard case .nothing = queue.cancelled() else {
      Issue.record("cancelled twice")
      return
    }
    _ = queue.add(Self.drop("b.txt"))
    _ = queue.next()
    #expect(!queue.isCancelled)
    _ = queue.sent(1_000, of: 1_000)
    guard case .nothing = queue.cancelled() else {
      Issue.record("cancelled with every byte handed over")
      return
    }
  }

  @Test("empty files offered and waiting for their answer can be cancelled, as nothing of them is placed yet")
  func emptyCancels() {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    _ = queue.add(Self.drop("empty.txt"))
    var shown = queue.next()?.report ?? TransferReport(name: "", count: 0, stage: .reading)
    shown.stage = .sending(sent: 0, of: 0)
    _ = queue.show(shown)
    guard case .underWay = queue.cancelled() else {
      Issue.record("empty files not cancelled")
      return
    }
    #expect(queue.isCancelled)
  }

  @Test("a drop the link cut goes before those waiting, and cancelled while it waits, its offer is told once")
  func cutGoesFirst() throws {
    var (queue, shown) = Self.sending()
    _ = queue.add(Self.drop("b.txt"))
    let source = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)]).source
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 1_000, name: "a.txt"))
    var job = TransferJob(drop: Self.drop("a.txt"))
    job.cut = TransferJob.Cut(walk: FileWalk([URL(filePath: "/d/a.txt")], source: source), offer: offer, source: source)
    shown.stage = .paused(sent: 10, of: 1_000)
    job.shown = shown
    var ended = Self.end(of: queue.keep(job, shown: shown))
    #expect(ended == nil && queue.stage == .paused(sent: 10, of: 1_000))
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/a.txt")])
    ended = Self.end(of: queue.keep(job, shown: shown))
    #expect(ended == nil)
    guard case .waiting(let waited) = queue.cancelled() else {
      Issue.record("the drop waiting for the connection wasn't cancelled")
      return
    }
    #expect(waited.cut?.offer == offer)
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/b.txt")])
    #expect(queue.serve(wake: {}) == offer)
    #expect(queue.serve(wake: {}) == nil)
  }

  @Test("a drop waiting for the connection shows again with those behind it, and isn't kept once the visit is over")
  func pausedShows() {
    var (queue, shown) = Self.sending()
    shown.stage = .paused(sent: 0, of: 1_000)
    var job = TransferJob(drop: Self.drop("a.txt"))
    job.shown = shown
    var ended = Self.end(of: queue.keep(job, shown: shown))
    #expect(ended == nil)
    _ = queue.add(Self.drop("b.txt"))
    #expect(queue.ended(shown).waiting == 1)
    #expect(queue.stage == nil)
    #expect(queue.showPaused()?.waiting == 1)
    #expect(queue.stage == .paused(sent: 0, of: 1_000))
    _ = queue.closed()
    ended = Self.end(of: queue.keep(job, shown: shown))
    #expect(ended == .dropped)
  }

  @Test("a paste taken from those waiting is under way at once, so dropping pastes cancels it before its run begins")
  func pasteTakenIsCancelled() {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    _ = queue.add(Self.drop("b.png", purpose: .pastedPicture))
    #expect(queue.next() != nil)
    let dropped = queue.droppedPastes()
    #expect(dropped.waiting.isEmpty)
    #expect(queue.isCancelled)
    #expect(queue.cancelling {})
  }

  @Test("files pasted to be kept, taken up after a cut, are no paste the person's newer copy cancels")
  func keptPasteTakenUpNotDropped() throws {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    let source = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)]).source
    let offer = try #require(FileOffer(purpose: .kept, items: 1, bytes: 1, name: "a.txt"))
    var job = TransferJob(drop: Self.drop("a.txt", purpose: .pastedFiles))
    job.cut = TransferJob.Cut(walk: FileWalk([URL(filePath: "/d/a.txt")], source: source), offer: offer, source: source)
    let shown = TransferReport(name: "a.txt", count: 1, stage: .paused(sent: 0, of: 1))
    _ = queue.keep(job, shown: shown)
    #expect(queue.next() != nil)
    _ = queue.droppedPastes()
    #expect(!queue.isCancelled)
    #expect(!queue.sendsPaste)
  }

  @Test("a drop let go at a place waits until the session's display is known, and again on the next session")
  func dropWaitsForItsDisplay() {
    var queue = TransferQueue(awaitsDisplay: true)
    let woken = Recorder<Bool>()
    _ = queue.serve { woken.record(true) }
    _ = queue.add(Self.drop("a.txt"))
    _ = queue.add(Self.drop("b.txt"))
    #expect(queue.next() == nil)
    queue.knowsPlaces()?()
    #expect(woken.all == [true])
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/a.txt")])
    _ = queue.stopServing()
    _ = queue.serve(wake: {})
    #expect(queue.next() == nil)
    _ = queue.knowsPlaces()
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/b.txt")])
  }

  @Test("word that the display is known, come once its session stopped serving, lets no drop go on the next one")
  func lateDisplayWordLetsNothingGo() {
    var queue = TransferQueue(awaitsDisplay: true)
    _ = queue.serve(wake: {})
    _ = queue.stopServing()
    _ = queue.knowsPlaces()
    _ = queue.serve(wake: {})
    _ = queue.add(Self.drop("a.txt"))
    #expect(queue.next() == nil)
  }

  @Test("a drop kept to go afresh, never taken by the other Mac, waits for the next session's display as a new one")
  func keptFreshWaitsForItsDisplay() {
    var queue = TransferQueue(awaitsDisplay: true)
    _ = queue.serve(wake: {})
    _ = queue.knowsPlaces()
    _ = queue.add(Self.drop("a.txt"))
    let job = queue.next()
    #expect(job != nil)
    let shown = TransferReport(name: "a.txt", count: 1, stage: .paused(sent: 0, of: 1))
    #expect(Self.end(of: queue.keep(TransferJob(drop: Self.drop("a.txt")), shown: shown)) == nil)
    _ = queue.stopServing()
    _ = queue.serve(wake: {})
    #expect(queue.next() == nil)
    #expect(!queue.mayOffer)
    _ = queue.knowsPlaces()
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/a.txt")])
  }

  @Test("a paste dropped while it waited leaves the drop under way, its card and its cancel, as they were")
  func droppedPasteLeavesTheDrop() {
    var (queue, shown) = Self.sending()
    _ = queue.add(Self.drop("b.png", purpose: .pastedPicture))
    let dropped = queue.droppedPastes()
    #expect(dropped.waiting.count == 1)
    #expect(dropped.cancel == nil)
    #expect(!queue.isCancelled)
    #expect(queue.ended(shown, waited: true).waiting == 0)
    #expect(queue.stage == .sending(sent: 0, of: 1_000))
    guard case .underWay = queue.cancelled() else {
      Issue.record("the drop under way can no longer be cancelled")
      return
    }
  }

  @Test("pastes still waiting as a session ends fail, and drops wait for the next")
  func pastesEndWithTheSession() {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    _ = queue.add(Self.drop("a.txt"))
    _ = queue.add(Self.drop("b.png", purpose: .pastedPicture))
    let failed = queue.stopServing()
    #expect(failed.map(\.drop.purpose) == [.pastedPicture])
    #expect(queue.next()?.drop.purpose == .dropped)
    #expect(queue.next() == nil)
  }

  @Test("a cancel that comes as a cut run is kept ends it instead, and a run of it again keeps that cancel")
  func cancelWhileKept() throws {
    var (queue, shown) = Self.sending()
    guard case .underWay = queue.cancelled() else {
      Issue.record("the cancel didn't reach the run under way")
      return
    }
    queue.again()
    #expect(queue.isCancelled)
    shown.stage = .paused(sent: 10, of: 1_000)
    let ended = Self.end(of: queue.keep(TransferJob(drop: Self.drop("a.txt")), shown: shown))
    #expect(ended == .failed(.cancelled))
    _ = queue.add(Self.drop("b.txt"))
    _ = queue.next()
    #expect(!queue.isCancelled)
  }

  @Test("a cancel the link cut short ends the run, and the other Mac is told next session to throw its part away")
  func cancelCutShort() throws {
    var (queue, _) = Self.sending()
    let tree = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a.txt")], source: tree.source)
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 1, name: "a.txt"))
    let cut = TransferJob.Cut(walk: walk, offer: offer, source: tree.source)
    let before = queue.cancelledRun(cut: cut)
    #expect(!before)
    guard case .underWay = queue.cancelled() else {
      Issue.record("the cancel didn't reach the run under way")
      return
    }
    let cancelled = queue.cancelledRun(cut: cut)
    #expect(cancelled)
    _ = queue.stopServing()
    let told = queue.serve(wake: {})
    #expect(told == offer)
  }
}
