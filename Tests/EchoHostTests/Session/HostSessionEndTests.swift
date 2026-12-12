import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

struct HostSessionEndTests {
  private let keys = SessionFixture.keys

  @Test("ended from here, the viewer is told on open lanes, and a viewport sent during the goodbye starts nothing")
  func endedHere() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let session: Void = SessionFixture.run(host, screen: screen, ended: ended)
    end.finish()
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    try? await viewer.control.send(.viewport(Viewport(display: 1, width: 800, height: 500)))
    close()
    _ = await session
    #expect(told)
    #expect(screen.starts.withLock { $0 } == 0)
  }

  @Test("ended from here on a link that doesn't take the goodbye, the picture stops without waiting for it")
  func goodbyeNeverHoldsThePicture() async throws {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fault = LinkFault()
    let screen = FakeScreen()
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let session: Void = SessionFixture.run(host.held(by: fault), screen: screen, ended: ended)
    fault.hold()
    end.yield(.goodbye)
    await eventually { screen.finished.withLock { $0 } }
    #expect(screen.finished.withLock { $0 })
    close()
    fault.release()
    _ = await session
  }

  @Test("handed over to the same viewer's next session, the picture is left running for it, the goodbye still told")
  func handedOver() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    let (ended, end) = AsyncStream<Closing>.makeStream()
    let retired = Mutex(0)
    async let session: Void? = try? HostSession.run(
      host,
      capturing: screen.capturing,
      posting: FakeHands().posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in },
      retire: { _ in retired.withLock { $0 += 1 } }
    )
    end.yield(.handOver)
    _ = await session
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    close()
    #expect(retired.withLock { $0 } == 1)
    #expect(!screen.finished.withLock { $0 })
  }
}
