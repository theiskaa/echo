import Dispatch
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

  @Test("the let go as input is shut lands after any input already being posted, never before it")
  func letGoAfterInputUnderWay() {
    let gate = InputGate(true)
    let order = Mutex<[String]>([])
    let inside = DispatchSemaphore(value: 0)
    let shut = DispatchSemaphore(value: 0)
    let done = DispatchSemaphore(value: 0)
    let queue = DispatchQueue.global()
    queue.async {
      _ = gate.admit {
        inside.signal()
        // The shut is given its chance to land meanwhile.
        _ = shut.wait(timeout: .now() + .milliseconds(200))
        order.withLock { $0.append("down") }
        return true
      }
      done.signal()
    }
    inside.wait()
    queue.async {
      gate.set(false) {
        order.withLock { $0.append("let go") }
      }
      shut.signal()
    }
    done.wait()
    _ = shut.wait(timeout: .now() + .seconds(5))
    #expect(order.withLock { $0 } == ["down", "let go"])
    #expect(!gate.admit { true })
  }
}
