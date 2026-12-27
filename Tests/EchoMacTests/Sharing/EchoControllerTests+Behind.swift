import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

// Another account in front on this Mac: one copy of Echo listens on a Mac, so this account's gives way until it is
// back.
extension EchoControllerTests {
  @Test(
    "sharing stops as another account comes in front, saying why, and starts again as this one is back",
    .timeLimit(.minutes(1))
  )
  func sharesOnlyInFront() async {
    await EchoController.withSharing { echo, held, _ in
      echo.accountMoved(behind: true)
      await eventually { held.log == [.run(1), .stopBehind(1), .cancelled(1)] }
      #expect(echo.service == nil)
      // The switch stays as the person set it.
      #expect(echo.sharing)
      #expect(echo.preferences.shareThisMac)
      held.end(run: 1, throwing: .closed)
      echo.accountMoved(behind: false)
      await held.ran(2)
      #expect(echo.sharing)
    }
  }

  @Test("a copy opened while another account is in front listens only once its own is", .timeLimit(.minutes(1)))
  func openedBehind() async {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held, isBehind: true)
    #expect(echo.service == nil)
    echo.accountMoved(behind: false)
    await held.ran(1)
    #expect(echo.sharing)
  }

  @Test(
    "a copy opened behind another account, that never kept that it shared, listens in front with something paired",
    .timeLimit(.minutes(1))
  )
  func pairedOpenedBehind() async throws {
    let held = HeldServing()
    defer { held.endAll() }
    let choices = PreferenceStore.inMemory()
    choices.set("allow", forKey: "introduction")
    let on = Preferences(choices)
    on.shareThisMac = true
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    try await store.remember(PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true))
    let echo = EchoController.keyed(store, preferences: on, serving: held.serving, isBehind: true)
    await untilObserved { echo.sharing }
    #expect(echo.service == nil)
    echo.accountMoved(behind: false)
    await held.ran(1)
  }

  @Test("quitting waits for every goodbye still under way as sharing stops", .timeLimit(.minutes(1)))
  func quitWaitsForStops() async {
    let held = HeldServing(holdsStops: true)
    defer { held.endAll() }
    let echo = EchoController.sharing(held)
    await held.ran(1)
    echo.accountMoved(behind: true)
    echo.accountMoved(behind: false)
    echo.send(.share(false))
    async let left = { @MainActor in
      await echo.prepareToQuit()
      return echo.stopsUnderway
    }()
    await eventually { held.log.contains(.stopBehind(1)) && held.log.contains(.stop(2)) }
    held.finishStop(2)
    held.finishStop(1)
    #expect(await left == 0)
  }

  @Test("sharing the person switched off stays off as their account comes back in front")
  func offStaysOff() {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held, isBehind: true)
    echo.send(.share(false))
    echo.accountMoved(behind: false)
    #expect(!echo.sharing)
    #expect(echo.service == nil)
  }

  @Test(
    "sharing that couldn't listen stops waiting behind another account, and tries at once as this one is back",
    .timeLimit(.minutes(1))
  )
  func triesAtOnceInFront() async {
    await EchoController.withSharing { echo, held, pauses in
      held.end(run: 1, throwing: .cantListen)
      await pauses.asked(for: HostService.stopHolds)
      echo.accountMoved(behind: true)
      #expect(pauses.holding(HostService.stopHolds) == 0)
      echo.accountMoved(behind: false)
      await held.ran(2)
      #expect(echo.problem == nil)
    }
  }

  @Test("a problem the service had is no longer said once it stopped for another account", .timeLimit(.minutes(1)))
  func problemGoesWithService() async {
    await EchoController.withSharing { echo, _, _ in
      var state = HostState()
      state.problem = .pairedMacsUnsaved
      await echo.heard(state)
      #expect(echo.problem == .link(.pairedMacsUnsaved))
      echo.accountMoved(behind: true)
      #expect(echo.problem == nil)
    }
  }

  @Test("Echo closed for an update stays closed as its account comes back in front", .timeLimit(.minutes(1)))
  func closedStaysClosed() async {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held, isBehind: true)
    echo.shutForUpdate(true)
    echo.accountMoved(behind: false)
    #expect(echo.service == nil)
    echo.resumeAfterUpdate()
    await held.ran(1)
  }

  @Test("a new copy behind another account takes over from one that shared, as it listens only in front")
  func takesOverBehind() {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held, isBehind: true)
    #expect(echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
    #expect(echo.takesOver(.unsaid))
  }

  @Test("a new copy that can't share takes nothing over from one that shared, behind another account too")
  func keylessBehind() {
    let on = Preferences(PreferenceStore.inMemory())
    on.shareThisMac = true
    let echo = EchoController.keyless(on)
    echo.accountMoved(behind: true)
    #expect(!echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
    #expect(!echo.takesOver(.unsaid))
  }
}
