import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

/// The shared Mac's session handing its tailnet's Macs over, against a viewer's side read by hand.
struct HostSessionTailnetTests {
  @Test("an ask for the tailnet's Macs left waiting as the session ends is never answered, nor are the Macs read")
  func closedAsItEnds() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (frames, output) = AsyncStream<EncodedFrame>.makeStream()
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        output.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let (locks, unlock) = AsyncStream<Bool>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { _ in nil },
      again: {},
      copy: { _ in false },
      drags: .still,
      locks: locks,
      finish: { unlock.finish() }
    )
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let (gate, open) = AsyncStream<Void>.makeStream()
    let routesAsked = Mutex(false)
    let macsRead = Mutex(0)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let session: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in },
      routes: {
        routesAsked.withLock { $0 = true }
        for await _ in gate {
          break
        }
        return [route]
      },
      tailnetMacs: {
        macsRead.withLock { $0 += 1 }
        return []
      }
    )
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await eventually { routesAsked.withLock { $0 } }
    end.yield(.goodbye)
    while try await viewer.control.receive() != .notice(.ended) {}
    open.yield()
    open.finish()
    while try await viewer.control.receive() != .routes(Routes(firstOf: [route])) {}
    await settle()
    close()
    _ = await session
    #expect(macsRead.withLock { $0 } == 0)
  }
}
