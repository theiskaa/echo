import Testing

@testable import EchoHost

// What each use of the viewer's input does in each phase of a session, as one table, and how control and the lock
// narrow it.
extension InputGateTests {
  // The table: the phases each use goes in.
  private static let table: [InputUse: Set<InputPhase>] = [
    .keys: [.open],
    .offers: [.open],
    .fetches: [.open],
    .drops: [.waiting, .open],
    .sends: [.waiting, .open, .closed],
    .resumes: [.waiting, .open],
    .pastes: [.open],
    .placing: [.open],
  ]

  // A gate in `phase`, the viewer allowed or not, the screen locked or not.
  private static func gate(_ phase: InputPhase, allowed: Bool = true, locked: Bool = false) -> InputGate {
    let gate = InputGate(allowed, waiting: phase == .waiting, lock: LockNotice(locked: locked, number: 1))
    switch phase {
    case .waiting, .open:
      break
    case .closed:
      gate.close()
    case .withdrawn:
      gate.withdraw()
    }
    return gate
  }

  @Test("each use goes only in the phases the table says, while the viewer may control and the screen is unlocked")
  func phasesTable() {
    for phase in [InputPhase.waiting, .open, .closed, .withdrawn] {
      let gate = Self.gate(phase)
      #expect(gate.phase == phase)
      for use in InputUse.allCases {
        let goes = Self.table[use]?.contains(phase) == true
        #expect(gate.permits(use) == goes, "\(use) in \(phase)")
        #expect(gate.may(use) == goes, "\(use) in \(phase)")
        #expect(gate.allows(use) == goes, "\(use) in \(phase)")
        #expect(gate.goes(use, since: gate.stops) == goes, "\(use) in \(phase)")
      }
      #expect((gate.admit { true } != nil) == (phase == .open))
      #expect(gate.isShut == (phase == .closed || phase == .withdrawn))
    }
  }

  @Test("without control nothing goes, and while locked nothing goes but keys, which posting holds back itself")
  func controlAndLock() {
    for phase in [InputPhase.waiting, .open, .closed, .withdrawn] {
      let barred = Self.gate(phase, allowed: false)
      let locked = Self.gate(phase, locked: true)
      for use in InputUse.allCases {
        let goes = Self.table[use]?.contains(phase) == true
        #expect(barred.permits(use) == goes && !barred.may(use) && !barred.allows(use), "\(use) in \(phase)")
        #expect(locked.may(use) == goes && !locked.allows(use), "\(use) in \(phase)")
      }
      #expect(barred.admit { true } == nil)
      #expect((locked.admit { true } != nil) == (phase == .open))
    }
  }

  @Test("a phase only moves on: a gate closed or withdrawn never opens, and one withdrawn is never only closed")
  func phasesMoveOn() {
    let closed = Self.gate(.waiting)
    closed.close()
    closed.open()
    #expect(closed.phase == .closed)
    let withdrawn = Self.gate(.open)
    withdrawn.withdraw()
    withdrawn.close()
    withdrawn.open()
    #expect(withdrawn.phase == .withdrawn)
  }

  @Test("a use that waits for the session replaced to let go is let on as the gate opens, closes or is withdrawn")
  func releasedOnEveryEnd() async {
    let open = Self.gate(.open)
    await open.released()
    for end in [InputGate.open, InputGate.close, InputGate.withdraw] {
      let gate = Self.gate(.waiting)
      async let released: Void = gate.released()
      end(gate)()
      await released
    }
  }
}
