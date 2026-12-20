import EchoFront
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoMac

// Sharing's lifetime, with each run of the service and each stop held until the test ends it.
extension EchoControllerTests {
  // Echo with a key and sharing left on, so its first service runs as it opens.
  private func sharing(
    _ held: HeldServing,
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never
  ) -> EchoController {
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    return EchoController.keyed(
      PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make()),
      preferences: preferences,
      serving: held.serving,
      pause: pause
    )
  }

  @Test("sharing switched off and on at once listens again only once the run before has ended", .timeLimit(.minutes(1)))
  func offAndOn() async {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = sharing(held)
    await held.ran(1)
    echo.send(.share(false))
    #expect(!echo.sharing)
    #expect(echo.guarding)
    echo.send(.share(true))
    #expect(echo.sharing)
    await eventually { echo.stopsUnderway == 0 }
    await settle()
    #expect(held.log == [.run(1), .stop(1), .cancelled(1)])
    held.end(run: 1, throwing: .closed)
    await held.ran(2)
    #expect(held.log == [.run(1), .stop(1), .cancelled(1), .run(2)])
    #expect(echo.sharing)
    #expect(echo.problem == nil)
  }

  @Test(
    "a run switched off that fails late still says so, but neither stops nor retries the sharing after it",
    .timeLimit(.minutes(1))
  )
  func oldRunFailsLate() async {
    let held = HeldServing()
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held) { try await pauses.pause($0) }
    await held.ran(1)
    echo.send(.share(false))
    echo.send(.share(true))
    await eventually { echo.stopsUnderway == 0 }
    held.end(run: 1, throwing: .cantListen)
    await held.ran(2)
    await eventually { echo.problem == .link(.cantListen) }
    await settle()
    #expect(echo.sharing)
    #expect(echo.stopsUnderway == 0)
    #expect(pauses.holding(ShareAgain.wait(after: 0)) == 0)
    #expect(held.log == [.run(1), .stop(1), .cancelled(1), .run(2)])
  }

  @Test(
    "a deliberate stop guards Echo's windows until the service has stopped, then cancels its run and starts nothing",
    .timeLimit(.minutes(1))
  )
  func deliberateStop() async {
    let held = HeldServing(holdsStops: true)
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held) { try await pauses.pause($0) }
    await held.ran(1)
    echo.send(.share(false))
    await eventually { held.log.contains(.stop(1)) }
    #expect(!echo.sharing)
    #expect(echo.guarding)
    #expect(!echo.isIdle)
    #expect(held.log == [.run(1), .stop(1)])
    held.finishStop(1)
    await eventually { echo.stopsUnderway == 0 }
    #expect(held.log == [.run(1), .stop(1), .cancelled(1)])
    #expect(!echo.guarding)
    #expect(echo.isIdle)
    held.end(run: 1, throwing: .closed)
    await settle()
    #expect(held.runs == 1)
    #expect(echo.problem == nil)
    #expect(pauses.holding(ShareAgain.wait(after: 0)) == 0)
  }

  @Test(
    "an update lets the run go and keeps the switch on, and sharing listens again as Echo opens",
    .timeLimit(.minutes(1))
  )
  func updateLetsGo() async {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = sharing(held)
    await held.ran(1)
    async let closed = echo.closeIfIdle()
    await eventually { held.log.contains(.cancelled(1)) }
    held.end(run: 1, throwing: .closed)
    #expect(await closed == .closed)
    #expect(echo.sharing)
    #expect(echo.isClosed)
    #expect(echo.sharedAsClosed)
    #expect(echo.problem == nil)
    #expect(held.runs == 1)
    echo.resumeAfterUpdate()
    await held.ran(2)
    #expect(!echo.isClosed)
    #expect(echo.sharing)
  }

  @Test("Reopen lets the run go and starts none; a Reopen that fails shares again and says so", .timeLimit(.minutes(1)))
  func reopen() async {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = sharing(held)
    await held.ran(1)
    echo.beginReopen()
    async let gone: Void = echo.letGoForReopen()
    await eventually { held.log.contains(.cancelled(1)) }
    held.end(run: 1, throwing: .closed)
    await gone
    await settle()
    #expect(held.runs == 1)
    #expect(echo.sharing)
    echo.reopenFailed()
    await held.ran(2)
    #expect(echo.problem == .reopenFailed)
    #expect(echo.sharing)
  }
}
