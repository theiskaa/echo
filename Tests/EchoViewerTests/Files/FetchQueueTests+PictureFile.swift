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

  @Test("one picture file comes by itself only once control was given back, never as the picture was only covered")
  func pictureFileAfterGiveBack() throws {
    var (given, givenSession, _) = Self.phone()
    let brought = given.offer(try Self.screenshot(), from: givenSession, writes: true, handedBack: true, at: .zero)
    #expect(brought.choice == .bring)
    var (covered, session, woken) = Self.phone()
    let asked = covered.offer(try Self.screenshot(), from: session, writes: true, handedBack: false, at: .zero)
    #expect(asked.choice == .ask && asked.wake == nil)
    // Control given back afterwards brings the file waiting for Bring, as the let go it answered would have.
    covered.handedBack(at: .seconds(1))?()
    #expect(woken.all.count == 1)
    guard case .fetch(let wanted) = covered.next(), case .copied(let offered) = wanted.taken else {
      Issue.record("the picture file wasn't fetched once control was given back")
      return
    }
    #expect(offered.id == 1 && !wanted.asked && wanted.since == 3)
    // Several files waiting for Bring stay there as control is given back.
    var (files, filesSession, filesWoken) = Self.phone()
    _ = files.offer(try Self.several(1), from: filesSession, writes: true, handedBack: false, at: .zero)
    #expect(files.handedBack(at: .seconds(1)) == nil)
    #expect(filesWoken.all.isEmpty && files.asks)
  }

  @Test("files to ask about offered while a fetch is under way wait for Bring, and their card shows once it ends")
  func asksAfterFetch() throws {
    var (queue, session, _) = Self.phone()
    _ = queue.offer(try Self.screenshot(1), from: session, writes: true, handedBack: true, at: .zero)
    guard case .fetch(let wanted) = queue.next() else {
      Issue.record("the picture file wasn't fetched")
      return
    }
    _ = queue.began(wanted, from: 0)
    queue.letGo(at: .seconds(1), since: 3)
    let later = queue.offer(try Self.several(2), from: session, writes: true, handedBack: true, at: .seconds(1))
    #expect(later.choice == .leave)
    #expect(queue.asks)
    let finished = queue.finished(.ended(.dropped), resumed: false, sessionEnding: false)
    #expect(finished.asks?.id == 2)
    #expect(queue.asks)
    // Its card shows once: the next fetch to end shows nothing more.
    #expect(queue.finished(.ended(.dropped), resumed: false, sessionEnding: false).asks == nil)
  }
}
