import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Offers that come while a phone holds the other Mac, made as the person copied there.
extension FetchQueueTests {
  private static func report(_ id: UInt32 = 1) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
  }

  private static func picture(_ id: UInt32 = 1) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedPicture, items: 1, bytes: 400, name: "Picture.png"))
  }

  // A queue on a phone, a session serving, that never let go of the Mac, its wake-ups counted.
  private static func holdingPhone() -> (FetchQueue, Fetches.Session, Recorder<Bool>) {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    let woken = Recorder<Bool>()
    queue.serve(wake: { woken.record(true) })
    return (queue, session, woken)
  }

  @Test("a picture offered as a phone holds the Mac comes by itself, judged by the clipboard as it came")
  func pictureAsMade() throws {
    var (queue, session, woken) = Self.holdingPhone()
    let offered = queue.offer(try Self.picture(), from: session, writes: true, holding: 7, at: .zero)
    #expect(offered.choice == .bring)
    offered.wake?()
    #expect(woken.all.count == 1)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("the picture wasn't fetched")
      return
    }
    #expect(wanted.since == 7 && !wanted.asked)
    // Watching, with no let go, nothing is taken.
    var (watching, watched, _) = Self.holdingPhone()
    #expect(watching.offer(try Self.picture(), from: watched, writes: true, at: .zero).choice == .leave)
  }

  @Test("files offered as a phone holds the Mac wait for Bring unseen, their card shown only at the next let go")
  func filesAsMadeWaitUnseen() throws {
    var (queue, session, _) = Self.holdingPhone()
    let offered = queue.offer(try Self.report(), from: session, writes: true, holding: 7, at: .zero)
    #expect(offered.choice == .leave && offered.wake == nil && !offered.hides)
    #expect(queue.asks)
    let shownAtLetGo = queue.letGo(at: .seconds(1), since: 8)
    let shownAgain = queue.letGo(at: .seconds(2), since: 8)
    #expect(shownAtLetGo?.id == 1 && shownAgain == nil)
    // Bring takes it, whether its card showed or not.
    var (brought, broughtSession, woken) = Self.holdingPhone()
    _ = brought.offer(try Self.report(), from: broughtSession, writes: true, holding: 7, at: .zero)
    brought.bring(since: 7)?()
    #expect(woken.all.count == 1)
  }

  @Test("files offered as a phone holds the Mac put away a card shown before, and text copied after takes their place")
  func filesAsMadeReplaced() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3)
    #expect(queue.offer(try Self.report(1), from: session, writes: true, at: .zero).choice == .ask)
    let unseen = queue.offer(try Self.report(2), from: session, writes: true, holding: 4, at: .seconds(1))
    #expect(unseen.hides)
    let unseenShown = queue.textCopied()
    #expect(!unseenShown && !queue.asks)
    #expect(queue.letGo(at: .seconds(2), since: 5) == nil)
    // A card shown at a let go goes too once text copied after it comes.
    var (shown, shownSession, _) = Self.holdingPhone()
    shown.letGo(at: .zero, since: 3)
    #expect(shown.offer(try Self.report(), from: shownSession, writes: true, at: .zero).choice == .ask)
    let cardShown = shown.textCopied()
    #expect(cardShown && !shown.asks)
  }

  @Test("what the person asked for at a let go comes by itself though the phone holds the Mac again as it is offered")
  func askedBeforeHoldingAgain() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3, asked: true)
    #expect(queue.offer(try Self.report(), from: session, writes: true, holding: 4, at: .seconds(1)).choice == .bring)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("what was asked for isn't fetched")
      return
    }
    #expect(wanted.asked && wanted.since == 3)
    // Asked for once: the next offer as the phone holds the Mac waits for Bring.
    let next = queue.offer(try Self.report(2), from: session, writes: true, holding: 4, at: .seconds(2))
    #expect(next.choice == .leave && queue.asks)
  }

  @Test("a copy made as the phone held the Mac, come after the let go, leaves the let go's own newer one to answer")
  func twoOffersAfterOneLetGo() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3)
    #expect(queue.offer(try Self.report(1), from: session, writes: true, at: .zero).choice == .ask)
    #expect(queue.offer(try Self.picture(2), from: session, writes: true, at: .seconds(1)).choice == .bring)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("the newer offer isn't fetched")
      return
    }
    #expect(wanted.id == 2 && wanted.since == 3 && !queue.asks)
    // On a Mac, one offer answers a let go.
    var mac = FetchQueue(alone: .anything)
    let macSession = mac.begin().session
    mac.letGo(at: .zero, since: 3)
    _ = mac.offer(try Self.report(1), from: macSession, writes: true, at: .zero)
    #expect(mac.offer(try Self.picture(2), from: macSession, writes: true, at: .seconds(1)).choice == .leave)
  }

  @Test("files made as the phone holds the Mac stop an older picture coming by itself, so it never lands over them")
  func newerFilesStopPicture() throws {
    var (queue, session, _) = Self.holdingPhone()
    _ = queue.offer(try Self.picture(1), from: session, writes: true, holding: 7, at: .zero)
    _ = queue.next()
    let told = Recorder<Bool>()
    #expect(!queue.cancelling { told.record(true) })
    let newer = queue.offer(try Self.report(2), from: session, writes: true, holding: 7, at: .seconds(1))
    #expect(newer.choice == .leave && queue.asks)
    newer.stop?()
    #expect(told.all.count == 1)
    let claimed = queue.claim()
    #expect(!claimed)
  }
}
