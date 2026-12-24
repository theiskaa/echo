import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

// A copy an update opened, from launch until it takes over from the copy it replaces.
@MainActor
struct EchoControllerTakeOverTests {
  @Test("a new copy takes over from one that shared only once its own sharing listens")
  func takesOverOnceListening() async {
    let on = Preferences(PreferenceStore.inMemory())
    on.shareThisMac = true
    let echo = EchoController.keyless(on)
    #expect(!echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
    var listening = HostState()
    listening.isListening = true
    await echo.heard(listening)
    #expect(echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
  }

  @Test("a new copy that waits for the introduction takes over from one that shared and never kept that it had")
  func takesOverWaiting() {
    let held = HeldServing()
    defer { held.endAll() }
    let choices = PreferenceStore.inMemory()
    choices.set("allow", forKey: "introduction")
    let echo = EchoController.sharing(held, choices: choices)
    #expect(echo.service == nil)
    #expect(echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
  }

  @Test("a new copy after one that never kept that it shared listens on any page, to take over, with something paired")
  func listensWithPaired() async throws {
    let held = HeldServing()
    defer { held.endAll() }
    let choices = PreferenceStore.inMemory()
    choices.set("allow", forKey: "introduction")
    let on = Preferences(choices)
    on.shareThisMac = true
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    try await store.remember(PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true))
    let echo = EchoController.keyed(store, preferences: on, serving: held.serving, handingOver: true)
    await held.ran(1)
    #expect(echo.sharing)
  }

  @Test("a copy opened to take over keeps its switch and its Macs shut until it takes over")
  func shutUntilTakingOver() {
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = EchoController.keyless(preferences, handingOver: true)
    #expect(echo.isClosed)
    echo.send(.share(false))
    #expect(preferences.shareThisMac)
    echo.takeOver()
    #expect(!echo.isClosed)
    echo.send(.share(false))
    #expect(!preferences.shareThisMac)
  }

  @Test("a copy taking over reads the person's sharing again, as the copy before it left it on quitting")
  func takeOverReadsAgain() {
    let store = PreferenceStore.inMemory()
    let incoming = Preferences(store)
    incoming.shareThisMac = true
    let echo = EchoController.keyless(incoming, handingOver: true)
    let outgoing = Preferences(store)
    outgoing.shareThisMac = false
    echo.takeOver()
    #expect(!incoming.shareThisMac)
    #expect(!echo.sharing)
  }
}
