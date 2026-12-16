import Testing

@testable import EchoHost

// Whether what was offered since a count of stops still goes: only while nothing stopped input since, the viewer may
// control and the screen is unlocked.
extension InputGateTests {
  private static func goes(_ gate: InputGate, since stops: Int) -> Bool {
    gate.offerGoes(since: stops)
  }

  @Test(
    "an offer goes on until a lock, a loss of control or the end here, and not again after an unlock or control back"
  )
  func offerSince() {
    let gate = InputGate(true)
    let first = gate.stops
    #expect(Self.goes(gate, since: first))
    gate.lock(true)
    #expect(!Self.goes(gate, since: first))
    #expect(!Self.goes(gate, since: gate.stops))
    gate.lock(false)
    #expect(!Self.goes(gate, since: first))
    let unlocked = gate.stops
    #expect(Self.goes(gate, since: unlocked))
    gate.set(false)
    #expect(!Self.goes(gate, since: unlocked))
    gate.set(true)
    #expect(!Self.goes(gate, since: unlocked))
    let back = gate.stops
    #expect(Self.goes(gate, since: back))
    gate.withdraw()
    #expect(!Self.goes(gate, since: back))
    #expect(!Self.goes(gate, since: gate.stops))
  }

  @Test("an offer never goes while the session replaced still lets go, though nothing stopped")
  func offerWaiting() {
    let gate = InputGate(true, waiting: true)
    #expect(!Self.goes(gate, since: gate.stops))
    gate.open()
    #expect(Self.goes(gate, since: gate.stops))
  }

  @Test("a transfer under way goes on while the session replaced still lets go, and stops as an offer does after")
  func sendWaiting() {
    let gate = InputGate(true, waiting: true)
    let stops = gate.stops
    #expect(gate.sendGoes(since: stops) && gate.mayControl)
    gate.open()
    gate.lock(true)
    #expect(!gate.sendGoes(since: stops))
    gate.lock(false)
    let back = gate.stops
    gate.withdraw()
    #expect(!gate.sendGoes(since: back) && !gate.mayControl)
  }

  @Test("closing input as the session's tasks end shuts what input brings, and not what the viewer may take up")
  func closedLeavesControl() {
    let gate = InputGate(true)
    #expect(gate.isOpen)
    gate.close()
    #expect(!gate.isOpen && gate.isShut && !gate.isWithdrawn)
    #expect(gate.mayControl && gate.sendGoes(since: gate.stops))
  }
}
