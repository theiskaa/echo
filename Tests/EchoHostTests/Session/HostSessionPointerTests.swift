import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionPointerTests {
  @Test("this Mac's pointer is in the picture only while the viewer may not control it, by leave or by Accessibility")
  func followsControl() async throws {
    let screen = FakeScreen()
    let hands = FakeHands()
    let grant = Grant(false)
    let clock = ManualClock()
    try await SessionFixture.visit(
      screen: screen,
      hands: hands,
      controlGrant: grant,
      on: clock
    ) { (viewer: Link) async throws in
      #expect(try await Self.told(viewer) == .watchOnly)
      #expect(screen.pointers.last == true)
      grant.answer(true)
      #expect(try await Self.told(viewer) == .controlBack)
      #expect(screen.pointers.last == false)
      hands.allowed.withLock { $0 = false }
      await clock.until(asleep: HostSession.recheck)
      clock.advance(by: HostSession.recheck)
      #expect(try await Self.told(viewer) == .accessibilityOff)
      #expect(screen.pointers.last == true)
    }
  }

  @Test("as a viewer that only watched is given control, Accessibility is read again, not taken as it began")
  func readsAccessibilityAgain() {
    let (_, host, _) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands()
    hands.allowed.withLock { $0 = false }
    let grant = Grant(false)
    let session = SessionFixture.made(host, hands: hands, controlGrant: grant)
    let wires = HostSession.Wires(gate: session.startingGate())
    session.followControlGrant(wires)
    hands.allowed.withLock { $0 = true }
    grant.answer(true)
    #expect(wires.gate.controlNotice == .controlBack)
  }

  // The next notice of whether the viewer may control, skipping others.
  private static func told(_ viewer: Link) async throws -> Notice {
    try await SessionFixture.next(on: viewer) {
      guard case .notice(let notice) = $0, [.watchOnly, .controlBack, .accessibilityOff].contains(notice) else {
        return nil
      }
      return notice
    }
  }
}
