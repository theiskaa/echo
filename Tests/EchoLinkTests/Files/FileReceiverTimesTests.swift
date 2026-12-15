import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

@Suite(.timeLimit(.minutes(1)))
struct FileReceiverTimesTests {
  @Test("a receiver times its transfer on the given clock and counts the wait for a stream that ended before done")
  func waitForTheEnd() async throws {
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let tree = FileTree()
    let partial = PartialArrival(offer, store: tree.store(at: "/in"))
    let stream = SideStream<FileMessage>(
      send: { _ in },
      receive: { (_: Int) async throws(LinkError) -> (kind: UInt8, body: Data)? in nil },
      finish: {},
      end: {}
    )
    let (asks, ask) = AsyncStream<Void>.makeStream()
    let (heard, hear) = AsyncStream<FileReceiving.Heard>.makeStream()
    let now = Mutex(Duration.seconds(10))
    async let line: String = {
      var receiver = FileReceiving.Receiver(
        partial,
        resumed: nil,
        stream: stream,
        ask: ask,
        heard: heard.makeAsyncIterator(),
        progress: { _ in },
        elapsed: { now.withLock { $0 } }
      )
      _ = await receiver.run()
      return receiver.times.receiving
    }()
    var asked = asks.makeAsyncIterator()
    await asked.next()
    now.withLock { $0 += .seconds(4) }
    hear.yield(.read(.success(nil)))
    #expect(await line == "in 4000 ms: waiting 4000 ms, writing 0 ms, unpacking 0 ms, 0 credits")
  }
}
