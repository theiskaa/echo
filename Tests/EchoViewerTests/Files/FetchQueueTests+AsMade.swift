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

  @Test("a picture offered as a phone holds the Mac asks first, its card shown at once, and comes only with Bring")
  func pictureAsMade() throws {
    var (queue, session, woken) = Self.holdingPhone()
    let offered = queue.offer(try Self.picture(), from: session, writes: true, holding: 7, at: .zero)
    #expect(offered.choice == .ask && offered.wake == nil && queue.asks)
    #expect(woken.all.isEmpty)
    queue.bring(since: 8)?()
    #expect(woken.all.count == 1)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("the picture wasn't fetched")
      return
    }
    #expect(wanted.since == 8 && wanted.asked)
    // Watching, with no let go, nothing is taken.
    var (watching, watched, _) = Self.holdingPhone()
    #expect(watching.offer(try Self.picture(), from: watched, writes: true, at: .zero).choice == .leave)
  }

  @Test("files offered as a phone holds the Mac take the place of a card shown before, and text copied after of theirs")
  func filesAsMadeReplaced() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3)
    #expect(queue.offer(try Self.report(1), from: session, writes: true, at: .zero).choice == .ask)
    #expect(queue.offer(try Self.report(2), from: session, writes: true, holding: 4, at: .seconds(1)).choice == .ask)
    let cardShown = queue.textCopied()
    #expect(cardShown && !queue.asks)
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
    queue.letGo(at: .zero, since: 7)
    #expect(queue.offer(try Self.picture(1), from: session, writes: true, at: .zero).choice == .bring)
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

  @Test("a let go the Mac answered with nothing copied gives a copy made after it no leave to come unasked")
  func nothingCopiedRetiresTheAsk() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3, asked: true)
    queue.nothingCopied()
    #expect(queue.offer(try Self.report(), from: session, writes: true, holding: 4, at: .seconds(1)).choice == .ask)
  }

  @Test("Bring answers only the offer whose card showed, never one that took its place since")
  func bringAnswersItsOwnOffer() throws {
    var (queue, session, woken) = Self.holdingPhone()
    _ = queue.offer(try Self.report(1), from: session, writes: true, holding: 7, at: .zero)
    let first = queue.ask
    _ = queue.offer(try Self.report(2), from: session, writes: true, holding: 7, at: .seconds(1))
    #expect(queue.bring(since: 7, ask: first) == nil && queue.asks)
    queue.bring(since: 7, ask: queue.ask)?()
    #expect(woken.all.count == 1)
  }

  @Test("text that answers a let go asked for gives a copy made after it no leave to come unasked")
  func textRetiresTheAsk() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 3, asked: true)
    _ = queue.textCopied()
    #expect(queue.offer(try Self.report(), from: session, writes: true, holding: 4, at: .seconds(1)).choice == .ask)
  }

  @Test("files made as the phone holds the Mac drop an older picture still waiting its turn, which never starts")
  func newerFilesDropWaitingPicture() throws {
    var (queue, session, _) = Self.holdingPhone()
    queue.letGo(at: .zero, since: 7)
    #expect(queue.offer(try Self.picture(1), from: session, writes: true, at: .zero).choice == .bring)
    let newer = queue.offer(try Self.report(2), from: session, writes: true, holding: 7, at: .seconds(1))
    #expect(newer.choice == .ask && queue.asks)
    if case .some = queue.next() {
      Issue.record("the older picture still starts")
    }
  }

  @Test("the card's ✕ puts away only the offer whose card showed, never one that took its place since")
  func putAwayOnlyItsOwnOffer() throws {
    var (queue, session, _) = Self.holdingPhone()
    _ = queue.offer(try Self.report(1), from: session, writes: true, holding: 7, at: .zero)
    let first = queue.ask
    _ = queue.offer(try Self.report(2), from: session, writes: true, holding: 7, at: .seconds(1))
    if case .putAway = queue.cancelled(ask: first) {
      Issue.record("the newer offer was put away")
    }
    #expect(queue.asks)
    if case .putAway = queue.cancelled(ask: queue.ask) {
    } else {
      Issue.record("the offer shown wasn't put away")
    }
    #expect(!queue.asks)
  }

  @Test("a picture that comes by itself never takes the place of files the person brought, still waiting their turn")
  func broughtStaysBeforePicture() throws {
    var (queue, session, _) = Self.holdingPhone()
    _ = queue.offer(try Self.report(1), from: session, writes: true, holding: 7, at: .zero)
    _ = queue.bring(since: 7)
    queue.letGo(at: .seconds(1), since: 8)
    _ = queue.offer(try Self.picture(2), from: session, writes: true, at: .seconds(1))
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("what was brought isn't fetched")
      return
    }
    #expect(wanted.id == 1 && wanted.asked)
  }
}
