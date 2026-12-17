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
    #expect(queue.letGo(at: .seconds(1), since: 8)?.id == 1)
    #expect(queue.letGo(at: .seconds(2), since: 8) == nil)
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
    queue.textCopied()
    #expect(!queue.asks)
    #expect(queue.letGo(at: .seconds(2), since: 5) == nil)
  }
}
