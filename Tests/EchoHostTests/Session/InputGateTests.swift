import Synchronization
import Testing

@testable import EchoHost

struct InputGateTests {
  @Test("input stopping is counted as control goes, the screen locks or the session ends here, once each time it stops")
  func stopsCounted() {
    let gate = InputGate(true)
    gate.set(true)
    gate.lock(false)
    #expect(gate.stops == 0)
    gate.set(false)
    gate.set(false)
    #expect(gate.stops == 1)
    gate.set(true)
    gate.lock(true)
    gate.lock(true)
    #expect(gate.stops == 2)
    gate.withdraw()
    gate.withdraw()
    #expect(gate.stops == 3)
  }

  @Test("input goes only while the person here lets the viewer control and Accessibility is on, and either stops it")
  func bothLetControl() {
    let gate = InputGate(false, granted: false, lock: .none)
    #expect(gate.controlNotice == .watchOnly)
    gate.set(true)
    #expect(gate.admit { true } == nil)
    gate.grant(true)
    #expect(gate.controlNotice == .controlBack)
    #expect(gate.admit { true } != nil)
    var letGo = 0
    gate.grant(false) { letGo += 1 }
    gate.set(false) { letGo += 1 }
    gate.set(true) { letGo += 1 }
    #expect(gate.admit { true } == nil)
    gate.grant(true) { letGo += 1 }
    gate.set(false) { letGo += 1 }
    #expect(gate.controlNotice == .accessibilityOff)
    #expect(letGo == 2)
  }

  @Test("input is posted, and the let go made as input is shut, under the gate's lock, so the two never overlap")
  func postAndLetGoUnderTheLock() {
    let gate = InputGate(true)
    let held = Mutex<[Bool]>([])
    #expect(
      gate.admit {
        held.withLock { $0.append(gate.isBusy) }
        return true
      } == 0
    )
    gate.set(false) {
      held.withLock { $0.append(gate.isBusy) }
    }
    #expect(held.withLock { $0 } == [true, true])
    #expect(!gate.isBusy)
    #expect(gate.admit { true } == nil)
  }
}

extension InputGate {
  // Whether the gate's lock is held now, read from inside a post or a let go.
  fileprivate var isBusy: Bool {
    state.withLockIfAvailable { _ in false } ?? true
  }
}
