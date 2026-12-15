import Testing

@testable import EchoHost

// Whether what was offered since a count of stops still goes: only while nothing stopped input since, the viewer may
// control and the screen is unlocked.
extension InputGateTests {
  // The rule a copy and a fetch check before each step.
  private static func goes(_ gate: InputGate, since stops: Int) -> Bool {
    gate.stops == stops && OfferGate.offers(mayControl: gate.isAllowed, locked: gate.isLocked)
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
}
