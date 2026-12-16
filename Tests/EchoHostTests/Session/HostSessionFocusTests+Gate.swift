import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

// The pointer's shape and the looks at the focus, against where the session stands as they are read.
extension HostSessionFocusTests {
  @Test("a pointer's shape read as the session is handed over, or across a lock and an unlock, is never told")
  func shapeReadAsShut() async throws {
    for shut in [Shut.handedOver, .lockedAndUnlocked] {
      let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
      let clock = ManualClock()
      let session = SessionFixture.made(host, on: clock)
      let wires = HostSession.Wires(gate: InputGate(true))
      let (reading, held) = (Told<Void>(), Release())
      let read: @Sendable () async -> PointerShape = {
        reading.record(())
        await held.wait()
        return .iBeam
      }
      try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { try await session.pointer(read, wires) }
        await clock.until(asleep: .milliseconds(50))
        clock.advance(by: .milliseconds(50))
        await reading.until { !reading.all.isEmpty }
        shut.shut(wires.gate)
        held.open()
        await clock.untilSleeping()
        group.cancelAll()
        try await group.waitForAll()
      }
      #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
      close()
    }
  }

  @Test("a look at the focus that waits out the app as the session is handed over looks at nothing")
  func lookAsClosed() async throws {
    let (_, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let (hands, clock) = (FakeHands(), ManualClock())
    let session = SessionFixture.made(host, hands: hands, on: clock)
    let wires = HostSession.Wires(gate: InputGate(true))
    wires.following.withLock { $0 = true }
    wires.look.yield(.keys)
    await withTaskGroup(of: Void.self) { group in
      group.addTask { await session.lookAtFocus(wires) }
      await clock.until(asleep: .milliseconds(100))
      wires.gate.close()
      wires.look.finish()
      clock.advance(by: .milliseconds(100))
      await group.waitForAll()
    }
    #expect(hands.focusLooks.withLock { $0 }.isEmpty)
    close()
  }

  // How input stops being taken while something is read.
  private enum Shut {
    case handedOver
    case lockedAndUnlocked

    func shut(_ gate: InputGate) {
      switch self {
      case .handedOver:
        gate.close()
      case .lockedAndUnlocked:
        gate.lock(true)
        gate.lock(false)
      }
    }
  }
}
