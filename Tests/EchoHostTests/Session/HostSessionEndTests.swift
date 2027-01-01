import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionEndTests {
  let keys = SessionFixture.keys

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

  @Test("a Mac turned away whose link never takes the goodbye is let go once the goodbye's time passes")
  func turnedAwayGoodbyeBounded() async {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fault = LinkFault()
    let clock = ManualClock()
    let held = host.held(by: fault)
    fault.hold()
    async let said: Void = HostSession.sayGoodbye(.goodbye, on: held) { try await clock.sleep(for: $0) }
    await eventually { clock.sleeping == 1 && fault.parked == 1 }
    clock.advance(by: HostSession.goodbye)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HostSession.goodbye)
    await said
    close()
    fault.release()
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
      ended: ended,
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

  @MainActor
  @Test("a session's folders are cleared off the actor it ran on, which a Stop and the next session wait for")
  func clearsOffItsActor() async throws {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    close()
    let onMain = Recorder<Bool>()
    var landing = FakeLanding().landing
    landing.folder.clear = { onMain.record(Thread.isMainThread) }
    try? await HostSession.run(
      host,
      capturing: FakeScreen().capturing,
      posting: FakeHands().posting,
      landing: landing
    )
    #expect(onMain.all == [false])
  }

  @Test("nothing of a session stays once it ended, its viewer let control or only watch", arguments: [true, false])
  func leavesNothing(_ controls: Bool) async throws {
    weak var grant: Grant?
    weak var hands: FakeHands?
    weak var screen: FakeScreen?
    do {
      let given = (grant: Grant(controls), hands: FakeHands(), screen: FakeScreen())
      (grant, hands, screen) = given
      try await SessionFixture.visit(
        screen: given.screen,
        hands: given.hands,
        controlGrant: given.grant
      ) { (viewer: Link) async throws in
        #expect(try await SessionFixture.answered(probe: 1, on: viewer))
      }
    }
    #expect(grant == nil)
    #expect(hands == nil)
    #expect(screen == nil)
  }
}
