import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

// Sharing that couldn't listen, tried again by the controller, with each run and wait held until the test ends it.
extension ShareAgainTests {
  @Test(
    "sharing that couldn't listen stops, says so, and starts again after its wait, then waits five minutes",
    .timeLimit(.minutes(1))
  )
  func listeningFails() async {
    await EchoController.withSharing { echo, held, pauses in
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
  }

  @Test(
    "another action clearing what went wrong leaves the wait to share again, and switching on starts the waits over",
    .timeLimit(.minutes(1))
  )
  func clearedFailureKeepsWait() async {
    await EchoController.withSharing { echo, held, pauses in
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
  }

  @Test(
    "a run that ends while Echo is closed for an update is neither stopped nor tried again",
    .timeLimit(.minutes(1))
  )
  func endsWhileClosed() async {
    await EchoController.withSharing { echo, held, pauses in
      echo.shutForUpdate(true)
      held.end(run: 1, throwing: .cantListen)
      await eventually { echo.problem == .link(.cantListen) }
      await settle()
      #expect(echo.sharing)
      #expect(held.log == [.run(1)])
      #expect(pauses.holding(HostService.stopHolds) == 0)
    }
  }

  @Test(
    "a wait to share again that ends once the person's choice reads off, as an update's copy left it, starts nothing",
    .timeLimit(.minutes(1))
  )
  func waitEndsOff() async {
    let choices = PreferenceStore.inMemory()
    await EchoController.withSharing(choices: choices) { echo, held, pauses in
      held.end(run: 1, throwing: .cantListen)
      await pauses.asked(for: HostService.stopHolds)
      Preferences(choices).shareThisMac = false
      echo.takeOver()
      pauses.end(HostService.stopHolds)
      await settle()
      #expect(held.runs == 1)
      #expect(!echo.sharing)
    }
  }

  @Test(
    "a wait ending while Echo is closed for an update starts nothing, and sharing comes back as Echo opens",
    .timeLimit(.minutes(1))
  )
  func waitEndsClosed() async {
    await EchoController.withSharing { echo, held, pauses in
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
}
