import EchoLink
import EchoWire
import Testing

@testable import EchoViewer

extension FetchQueueTests {
  private static func files(_ id: UInt32, bytes: UInt64) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 3, bytes: bytes, name: "report.pdf"))
  }

  @Test("files offered after a let go the person asked for are fetched at once as theirs, whatever their size")
  func askedLetGoFetches() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3, asked: true)
    let big = try Self.files(1, bytes: BringRule.most + 1)
    #expect(queue.offer(big, from: session, writes: true, at: .seconds(1)).choice == .bring)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("nothing to fetch")
      return
    }
    #expect(wanted.asked && wanted.since == 3 && wanted.id == 1)
  }

  @Test("a let go nobody asked for after one the person asked for takes the ask back, so what comes waits for Bring")
  func laterLetGoTakesAskBack() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3, asked: true)
    queue.letGo(at: .seconds(1), since: 3)
    #expect(queue.offer(try Self.files(1, bytes: 400), from: session, writes: true, at: .seconds(2)).choice == .ask)
  }

  @Test("a let go the person asked for again after one nobody asked for brings what comes at once")
  func askedAgainBrings() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3)
    queue.letGo(at: .seconds(1), since: 3, asked: true)
    #expect(queue.offer(try Self.files(1, bytes: 400), from: session, writes: true, at: .seconds(2)).choice == .bring)
  }

  @Test("a let go the person asked for too long before the last no longer counts, so files wait for Bring again")
  func oldAskForgotten() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3, asked: true)
    let later = BringRule.within + .seconds(1)
    queue.letGo(at: later, since: 3)
    #expect(queue.offer(try Self.files(1, bytes: 400), from: session, writes: true, at: later).choice == .ask)
  }

  @Test("the offer a let go the person asked for brought spends it, and the next let go waits for Bring again")
  func askSpent() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3, asked: true)
    #expect(queue.offer(try Self.files(1, bytes: 400), from: session, writes: true, at: .seconds(1)).choice == .bring)
    queue.letGo(at: .seconds(2), since: 3)
    #expect(queue.offer(try Self.files(2, bytes: 400), from: session, writes: true, at: .seconds(3)).choice == .ask)
  }

  @Test("a picture too big to hold is still too big after a let go the person asked for")
  func askedPictureTooBig() throws {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    queue.letGo(at: .zero, since: 3, asked: true)
    let picture = try #require(
      FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: HeldPicture.longest + 1, name: "Picture.png")
    )
    #expect(queue.offer(picture, from: session, writes: true, at: .seconds(1)).choice == .tooBig)
  }
}
