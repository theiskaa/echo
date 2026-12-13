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
    queue.start(holding: nil)
    shown.stage = .sending(sent: 0, of: 1_000)
    shown = queue.show(shown)
    return (queue, shown)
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
    queue.start(holding: nil)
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
    queue.start(holding: nil)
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
    var ended = queue.keep(job, shown: shown)
    #expect(ended == nil && queue.stage == .paused(sent: 10, of: 1_000))
    #expect(queue.next()?.drop.files == [URL(filePath: "/d/a.txt")])
    ended = queue.keep(job, shown: shown)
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
    var ended = queue.keep(job, shown: shown)
    #expect(ended == nil)
    _ = queue.add(Self.drop("b.txt"))
    #expect(queue.ended() == 1)
    #expect(queue.stage == nil)
    #expect(queue.showPaused()?.waiting == 1)
    #expect(queue.stage == .paused(sent: 0, of: 1_000))
    _ = queue.closed()
    ended = queue.keep(job, shown: shown)
    #expect(ended == .dropped)
  }

  @Test("a paste's card says how its ⌘V waits, and its hold ends once, by its transfer or its patience")
  func holds() {
    var queue = TransferQueue()
    _ = queue.serve(wake: {})
    let told = Recorder<PasteHold.Step?>()
    let number = queue.hold { told.record($0) }
    var drop = Self.drop("b.png", purpose: .pastedPicture)
    drop.hold = number
    _ = queue.add(drop)
    var shown = queue.next()?.report ?? TransferReport(name: "", count: 0, stage: .reading)
    queue.start(holding: number)
    shown = queue.show(shown)
    #expect(shown.hold?.isHolding == true)
    let late = queue.ranOut(number)
    #expect(late.step == .late && late.shown?.hold?.isLate == true)
    #expect(queue.ranOut(number).step == nil)
    let settled = queue.settle(drop, .landed(FileLanding(outcome: .onClipboard, name: "b.png")))
    settled?.tell()
    #expect(settled?.hold.isLate == true)
    #expect(told.all == [nil])
    #expect(queue.settle(drop, .dropped) == nil)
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
    queue.start(holding: nil, again: true)
    #expect(queue.isCancelled)
    shown.stage = .paused(sent: 10, of: 1_000)
    let ended = queue.keep(TransferJob(drop: Self.drop("a.txt")), shown: shown)
    #expect(ended == .failed(.cancelled))
    queue.start(holding: nil)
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
