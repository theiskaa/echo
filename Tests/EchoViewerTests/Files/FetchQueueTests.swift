import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink
@testable import EchoViewer

struct FetchQueueTests {
  private static func copy(_ id: UInt32 = 1, bytes: UInt64 = 400) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 1, bytes: bytes, name: "report.pdf"))
  }

  private static func drag(_ id: UInt32 = 9) throws -> DragOffered {
    let item = try #require(DragItem(.file, named: "notes.txt"))
    return try #require(DragOffered(id: id, items: [item]))
  }

  private static let nowhere = DragDelivery(deliver: { _ in nil }, failed: {})

  // A queue with a session serving, that Mac just let go.
  private static func serving(alone: BringAlone = .anything) -> (FetchQueue, Fetches.Session) {
    var queue = FetchQueue(alone: alone)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3)
    return (queue, session)
  }

  @Test("one offer is taken a let go, and the next let go takes one again")
  func oneOfferALetGo() throws {
    var (queue, session) = Self.serving()
    #expect(queue.offer(try Self.copy(1), from: session, writes: true, at: .seconds(1)).choice == .bring)
    #expect(queue.offer(try Self.copy(2), from: session, writes: true, at: .seconds(2)).choice == .leave)
    queue.letGo(at: .seconds(3), since: 4)
    #expect(queue.offer(try Self.copy(3), from: session, writes: true, at: .seconds(4)).choice == .bring)
  }

  @Test("a device that takes a picture alone fetches a copied picture now, and waits for Bring before small files")
  func pictureAlone() throws {
    var (pictures, session) = Self.serving(alone: .picture)
    let woken = Recorder<Bool>()
    pictures.serve(wake: { woken.record(true) })
    let picture = try #require(FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: 400, name: "a.png"))
    pictures.offer(picture, from: session, writes: true, at: .zero).wake?()
    #expect(woken.all.count == 1)
    var (files, filesSession) = Self.serving(alone: .picture)
    let asked = files.offer(try Self.copy(), from: filesSession, writes: true, at: .zero)
    #expect(asked.choice == .ask && asked.wake == nil)
  }

  @Test("an offer is left when it comes too long after the let go, from a session that ended, or with none serving")
  func offersLeft() throws {
    var (queue, session) = Self.serving()
    let late = BringRule.within + .seconds(1)
    #expect(queue.offer(try Self.copy(), from: session, writes: true, at: late).choice == .leave)
    let next = queue.begin().session
    queue.letGo(at: .zero, since: 0)
    #expect(queue.offer(try Self.copy(), from: session, writes: true, at: .zero).choice == .leave)
    #expect(queue.ended(next) != nil)
    queue.letGo(at: .zero, since: 0)
    #expect(queue.offer(try Self.copy(), from: next, writes: true, at: .zero).choice == .leave)
  }

  @Test("an offer fetched now wakes the loop, and one to ask about wakes it only at Bring")
  func wakes() throws {
    var (queue, session) = Self.serving()
    let woken = Recorder<Bool>()
    queue.serve(wake: { woken.record(true) })
    queue.offer(try Self.copy(), from: session, writes: true, at: .zero).wake?()
    #expect(woken.all.count == 1)
    queue.letGo(at: .zero, since: 0)
    let big = try Self.copy(2, bytes: BringRule.most + 1)
    let asked = queue.offer(big, from: session, writes: true, at: .zero)
    #expect(asked.choice == .ask && asked.wake == nil)
    queue.bring(since: 5)?()
    #expect(woken.all.count == 2)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("Bring fetched nothing")
      return
    }
    #expect(wanted.asked && wanted.since == 5 && wanted.id == 2)
    #expect(queue.bring(since: 6) == nil)
  }

  @Test("a drag a place took is fetched before a copy that waits, and neither takes the other's place")
  func dragFirst() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(1), from: session, writes: true, at: .zero)
    #expect(queue.drag(try Self.drag(9), from: session, delivery: Self.nowhere).taken)
    guard case .fetch(let first) = queue.next(), case .fetch(let second) = queue.next() else {
      Issue.record("two fetches didn't wait")
      return
    }
    #expect(first.id == 9 && second.id == 1)
    #expect(queue.next() == nil)
  }

  @Test("a fetch's share is told a whole percent at a time, and never moves back")
  func neverBack() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(bytes: 1_000), from: session, writes: true, at: .zero)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    #expect(queue.began(wanted, from: 500).stage == .getting(taken: 500, of: 1_000))
    #expect(queue.took(100, of: wanted) == nil)
    #expect(queue.took(505, of: wanted) == nil)
    #expect(queue.took(510, of: wanted)?.stage == .getting(taken: 510, of: 1_000))
    #expect(queue.took(400, of: wanted) == nil)
  }

  @Test("a drag's share starts from nothing until its bytes are counted, and a copy of no bytes has no more to show")
  func unknownShare() throws {
    var (queue, session) = Self.serving()
    _ = queue.drag(try Self.drag(), from: session, delivery: Self.nowhere)
    guard case .fetch(let dragged) = queue.next() else {
      Issue.record("no drag to fetch")
      return
    }
    _ = queue.began(dragged, from: 0)
    let counted = dragged.begun(
      with: try #require(FileOffer(purpose: .dragged, items: 1, bytes: 200, name: "notes.txt"))
    )
    #expect(queue.took(2, of: counted)?.stage == .getting(taken: 2, of: 200))
    _ = queue.finished(.ended(.dropped), resumed: false, sessionEnding: false)
    queue.letGo(at: .zero, since: 3)
    _ = queue.offer(try Self.copy(bytes: 0), from: session, writes: true, at: .zero)
    guard case .fetch(let empty) = queue.next() else {
      Issue.record("no copy to fetch")
      return
    }
    _ = queue.began(empty, from: 0)
    #expect(queue.took(0, of: empty) == nil)
  }

  @Test("leaving cancels a fetch the person asked for, drops the drag that waits, and lets what came by itself go on")
  func leaving() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(), from: session, writes: true, at: .zero)
    _ = queue.next()
    let told = Recorder<Bool>()
    #expect(!queue.cancelling { told.record(true) })
    #expect(queue.left().cancel == nil && !queue.isCancelled)
    _ = queue.finished(.ended(.dropped), resumed: false, sessionEnding: false)
    _ = queue.drag(try Self.drag(8), from: session, delivery: Self.nowhere)
    _ = queue.next()
    _ = queue.cancelling { told.record(true) }
    _ = queue.drag(try Self.drag(9), from: session, delivery: Self.nowhere)
    let left = queue.left()
    #expect(left.dropped?.id == 9)
    left.cancel?()
    #expect(told.all.count == 1 && queue.isCancelled)
    #expect(queue.left().cancel == nil)
  }

  @Test("a cancel that comes before the fetch can be told is passed on as soon as it can, and only once")
  func cancelBeforeTold() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(), from: session, writes: true, at: .zero)
    _ = queue.next()
    guard case .underWay(nil) = queue.cancelled() else {
      Issue.record("not cancelled as under way")
      return
    }
    #expect(queue.cancelling {})
    guard case .nothing = queue.cancelled() else {
      Issue.record("cancelled twice")
      return
    }
  }

  @Test("a session that a newer one took over from ends without touching what the newer one was offered")
  func olderSessionEnds() throws {
    var (queue, first) = Self.serving()
    let second = queue.begin().session
    queue.letGo(at: .zero, since: 0)
    _ = queue.offer(try Self.copy(bytes: BringRule.most + 1), from: second, writes: true, at: .zero)
    #expect(queue.ended(first) == nil)
    #expect(queue.ended(second)?.shown?.stage == .ended(.dropped))
  }

  @Test("those waiting for the fetches to settle go on once nothing is under way or waiting, and not before")
  func settles() throws {
    var (queue, session) = Self.serving()
    #expect(queue.wait(settled: {}) == nil)
    _ = queue.offer(try Self.copy(), from: session, writes: true, at: .zero)
    let gone = Recorder<Bool>()
    #expect(queue.wait(settled: { gone.record(true) }) != nil)
    if let stopped = queue.wait(settled: { gone.record(false) }) {
      queue.stopWaiting(stopped)
    }
    _ = queue.next()
    #expect(queue.settled().isEmpty)
    _ = queue.finished(.ended(.dropped), resumed: false, sessionEnding: false)
    for waiter in queue.settled() {
      waiter()
    }
    #expect(gone.all == [true])
    #expect(queue.settled().isEmpty)
  }

  private static func picture(_ id: UInt32) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedPicture, items: 1, bytes: 400, name: "Picture.png"))
  }

  @Test("an offer after two let goes with a copy made here between them waits for Bring, as either may be its own")
  func copyBetweenLetGosAsks() throws {
    var (queue, session) = Self.serving(alone: .picture)
    queue.letGo(at: .seconds(1), since: 4)
    #expect(queue.offer(try Self.picture(1), from: session, writes: true, at: .seconds(2)).choice == .ask)
  }

  @Test("an offer after two let goes with nothing copied here between them comes by itself, with the first count")
  func sameCountComes() throws {
    var (queue, session) = Self.serving(alone: .picture)
    queue.letGo(at: .seconds(1), since: 3)
    #expect(queue.offer(try Self.picture(1), from: session, writes: true, at: .seconds(2)).choice == .bring)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    #expect(wanted.since == 3)
  }

  @Test("a let go too long before the last no longer counts, so an offer after the last comes by itself with its count")
  func oldLetGoForgotten() throws {
    var (queue, session) = Self.serving(alone: .picture)
    let later = BringRule.within + .seconds(1)
    queue.letGo(at: later, since: 4)
    #expect(queue.offer(try Self.picture(1), from: session, writes: true, at: later).choice == .bring)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    #expect(wanted.since == 4)
  }

  @Test("a newer picture that comes by itself stops the older one under way, which then can't take the clipboard")
  func newerPictureSupersedes() throws {
    var (queue, session) = Self.serving(alone: .picture)
    _ = queue.offer(try Self.picture(1), from: session, writes: true, at: .zero)
    _ = queue.next()
    let told = Recorder<Bool>()
    #expect(!queue.cancelling { told.record(true) })
    queue.letGo(at: .seconds(1), since: 3)
    let newer = queue.offer(try Self.picture(2), from: session, writes: true, at: .seconds(1))
    #expect(newer.choice == .bring)
    newer.stop?()
    #expect(told.all.count == 1)
    let claimed = queue.claim()
    #expect(!claimed)
    let finished = queue.finished(.ended(.failed(.cancelled)), resumed: false, sessionEnding: false)
    #expect(finished.superseded)
    guard case .fetch(let next) = queue.next() else {
      Issue.record("the newer picture isn't fetched")
      return
    }
    #expect(next.id == 2 && next.since == 3)
    let newerClaims = queue.claim()
    #expect(newerClaims)
  }

  @Test("a picture the person asked for is never stopped by a newer one that comes by itself")
  func askedNotSuperseded() throws {
    var (queue, session) = Self.serving(alone: .picture)
    _ = queue.offer(try Self.copy(bytes: BringRule.most + 1), from: session, writes: true, at: .zero)
    _ = queue.bring(since: 3)
    _ = queue.next()
    queue.letGo(at: .seconds(1), since: 3)
    let newer = queue.offer(try Self.picture(2), from: session, writes: true, at: .seconds(1))
    #expect(newer.stop == nil)
    let askedClaims = queue.claim()
    #expect(askedClaims)
  }

  @Test("a cancel after Bring and before the loop takes it removes what waits, and nothing is fetched")
  func cancelBeforeNext() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(bytes: BringRule.most + 1), from: session, writes: true, at: .zero)
    _ = queue.bring(since: 3)
    guard case .queued(let removed) = queue.cancelled() else {
      Issue.record("what waits wasn't removed")
      return
    }
    #expect(removed.id == 1)
    #expect(queue.next() == nil)
  }

  @Test("a cancel and the clipboard's claim are one ordered decision: whichever comes first wins")
  func cancelOrClaim() throws {
    var (cancelFirst, session) = Self.serving()
    _ = cancelFirst.offer(try Self.copy(), from: session, writes: true, at: .zero)
    _ = cancelFirst.next()
    _ = cancelFirst.cancelled()
    let cancelledClaims = cancelFirst.claim()
    #expect(!cancelledClaims)
    var (claimFirst, other) = Self.serving()
    _ = claimFirst.offer(try Self.copy(), from: other, writes: true, at: .zero)
    _ = claimFirst.next()
    let claims = claimFirst.claim()
    #expect(claims)
    guard case .nothing = claimFirst.cancelled() else {
      Issue.record("a cancel after the claim still cancelled")
      return
    }
  }

  @Test("a cut fetch the person cancels as its stream ends is not kept after all, and its part arrived is thrown away")
  func cancelledAsKept() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(), from: session, writes: true, at: .zero)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    let offer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
    let tree = FileTree()
    let held = FetchHeld(
      wanted: wanted,
      offer: offer,
      into: .folder(tree.store(at: "/in"), URL(filePath: "/in")),
      partial: PartialArrival(offer, store: tree.store(at: "/in"))
    )
    let kept = queue.keep(held)
    #expect(kept)
    guard case .underWay = queue.cancelled() else {
      Issue.record("the cut fetch couldn't be cancelled")
      return
    }
    let finished = queue.finished(.paused(taken: 0, of: 400), resumed: false, sessionEnding: false)
    #expect(finished.dropped != nil)
    #expect(finished.cancelled)
    #expect(queue.next() == nil)
  }

  @Test("once closed, a fetch cut after it is never kept for the connection")
  func cutAfterClose() throws {
    var (queue, session) = Self.serving()
    _ = queue.offer(try Self.copy(), from: session, writes: true, at: .zero)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    let closed = queue.closed()
    #expect(closed == nil)
    let offer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
    let tree = FileTree()
    let held = FetchHeld(
      wanted: wanted,
      offer: offer,
      into: .folder(tree.store(at: "/in"), URL(filePath: "/in")),
      partial: PartialArrival(offer, store: tree.store(at: "/in"))
    )
    let kept = queue.keep(held)
    #expect(!kept)
    _ = queue.finished(.paused(taken: 0, of: 400), resumed: false, sessionEnding: true)
    #expect(queue.next() == nil)
  }

  @Test("text copied on the Mac after files that wait for Bring takes their place, and their card goes")
  func textTakesThePlaceOfAnAsk() throws {
    var (queue, session) = Self.serving()
    let big = queue.offer(try Self.copy(bytes: BringRule.most + 1), from: session, writes: true, at: .seconds(1))
    #expect(big.choice == .ask && queue.asks)
    let cardShown = queue.textCopied()
    #expect(cardShown && !queue.asks)
  }
}
