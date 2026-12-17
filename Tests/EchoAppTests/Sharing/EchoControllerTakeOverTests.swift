import EchoFront
import EchoFrontTestSupport
import EchoHost
import Testing

@testable import EchoApp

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
