import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoApp

// Sharing that couldn't listen, tried again by the controller, with each run and wait held until the test ends it.
extension ShareAgainTests {
  // Echo with a key and sharing left on, so its first service runs as it opens.
  private func sharing(
    _ held: HeldServing,
    _ pauses: HeldPauses,
    choices: PreferenceStore = .inMemory()
  ) -> EchoController {
    let preferences = Preferences(choices)
    preferences.shareThisMac = true
    return EchoController.keyed(
      PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make()),
      preferences: preferences,
      serving: held.serving
    ) { try await pauses.pause($0) }
  }

  @Test(
    "sharing that couldn't listen stops, says so, and starts again after its wait, then waits five minutes",
    .timeLimit(.minutes(1))
  )
  func listeningFails() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held, pauses)
    await held.ran(1)
    held.end(run: 1, throwing: .cantListen)
    await pauses.asked(for: HostService.stopHolds)
    #expect(!echo.sharing)
    #expect(echo.problem == .link(.cantListen))
    await eventually { held.log == [.run(1), .stop(1)] }
    pauses.end(HostService.stopHolds)
    await held.ran(2)
    #expect(echo.sharing)
    #expect(echo.problem == nil)
    held.end(run: 2, throwing: .cantListen)
    await pauses.asked(for: .seconds(300))
    #expect(!echo.sharing)
  }

  @Test(
    "another action clearing what went wrong leaves the wait to share again, and switching on starts the waits over",
    .timeLimit(.minutes(1))
  )
  func clearedFailureKeepsWait() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held, pauses)
    await held.ran(1)
    held.end(run: 1, throwing: .cantListen)
    await pauses.asked(for: HostService.stopHolds)
    echo.send(.forget(id: "nobody"))
    #expect(echo.problem == nil)
    #expect(pauses.holding(HostService.stopHolds) == 1)
    pauses.end(HostService.stopHolds)
    await held.ran(2)
    held.end(run: 2, throwing: .cantListen)
    await pauses.asked(for: .seconds(300))
    echo.send(.share(true))
    #expect(pauses.holding(.seconds(300)) == 0)
    await held.ran(3)
    held.end(run: 3, throwing: .cantListen)
    await pauses.asked(for: HostService.stopHolds)
  }

  @Test(
    "a run that ends while Echo is closed for an update is neither stopped nor tried again",
    .timeLimit(.minutes(1))
  )
  func endsWhileClosed() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held, pauses)
    await held.ran(1)
    echo.shutForUpdate(true)
    held.end(run: 1, throwing: .cantListen)
    await eventually { echo.problem == .link(.cantListen) }
    await settle()
    #expect(echo.sharing)
    #expect(held.log == [.run(1)])
    #expect(pauses.holding(HostService.stopHolds) == 0)
  }

  @Test(
    "a wait to share again that ends once the person's choice reads off, as an update's copy left it, starts nothing",
    .timeLimit(.minutes(1))
  )
  func waitEndsOff() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let choices = PreferenceStore.inMemory()
    let echo = sharing(held, pauses, choices: choices)
    await held.ran(1)
    held.end(run: 1, throwing: .cantListen)
    await pauses.asked(for: HostService.stopHolds)
    Preferences(choices).shareThisMac = false
    echo.takeOver()
    pauses.end(HostService.stopHolds)
    await settle()
    #expect(held.runs == 1)
    #expect(!echo.sharing)
  }

  @Test(
    "a wait ending while Echo is closed for an update starts nothing, and sharing comes back as Echo opens",
    .timeLimit(.minutes(1))
  )
  func waitEndsClosed() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held, pauses)
    await held.ran(1)
    held.end(run: 1, throwing: .cantListen)
    await pauses.asked(for: HostService.stopHolds)
    echo.shutForUpdate(true)
    pauses.end(HostService.stopHolds)
    await settle()
    #expect(held.runs == 1)
    echo.resumeAfterUpdate()
    await held.ran(2)
    #expect(echo.sharing)
  }
}
