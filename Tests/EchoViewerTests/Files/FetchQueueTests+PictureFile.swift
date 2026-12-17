import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink
@testable import EchoViewer

// One picture file copied there, and offers that come while a fetch is under way, on a phone.
extension FetchQueueTests {
  private static func screenshot(_ id: UInt32 = 1) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 1, bytes: 400, name: "Screenshot.png"))
  }

  private static func several(_ id: UInt32) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 3, bytes: 900, name: "a.pdf"))
  }

  // A queue on a phone, a session serving, that the phone just let go of, its wake-ups counted.
  private static func phone() -> (FetchQueue, Fetches.Session, Recorder<Bool>) {
    var queue = FetchQueue(alone: .picture)
    let session = queue.begin().session
    let woken = Recorder<Bool>()
    queue.serve(wake: { woken.record(true) })
    queue.letGo(at: .zero, since: 3)
    return (queue, session, woken)
  }

  @Test("one picture file comes by itself after a phone let go, however it let go, and several files wait for Bring")
  func pictureFileAfterLetGo() throws {
    var (queue, session, woken) = Self.phone()
    let brought = queue.offer(try Self.screenshot(), from: session, writes: true, at: .zero)
    #expect(brought.choice == .bring)
    brought.wake?()
    #expect(woken.all.count == 1)
    guard case .fetch(let wanted) = queue.next(), case .copied(let offered) = wanted.taken else {
      Issue.record("the picture file wasn't fetched")
      return
    }
    #expect(offered.id == 1 && !wanted.asked && wanted.since == 3)
    var (files, filesSession, filesWoken) = Self.phone()
    #expect(files.offer(try Self.several(1), from: filesSession, writes: true, at: .zero).choice == .ask)
    #expect(filesWoken.all.isEmpty && files.asks)
  }

  @Test("files to ask about offered while a fetch is under way wait for Bring, and their card shows once it ends")
  func asksAfterFetch() throws {
    var (queue, session, _) = Self.phone()
    _ = queue.offer(try Self.screenshot(1), from: session, writes: true, at: .zero)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("the picture file wasn't fetched")
      return
    }
    _ = queue.began(wanted, from: 0)
    queue.letGo(at: .seconds(1), since: 3)
    let later = queue.offer(try Self.several(2), from: session, writes: true, at: .seconds(1))
    #expect(later.choice == .leave)
    #expect(queue.asks)
    let finished = queue.finished(.ended(.dropped), resumed: false, sessionEnding: false)
    #expect(finished.asks?.id == 2)
    #expect(queue.asks)
    // Its card shows once: the next fetch to end shows nothing more.
    #expect(queue.finished(.ended(.dropped), resumed: false, sessionEnding: false).asks == nil)
  }
}
