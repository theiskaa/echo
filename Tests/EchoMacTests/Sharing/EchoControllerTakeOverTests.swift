import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoHost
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

  @Test("a copy taking over reads the person's sharing and lists again, as the copy before it left them on quitting")
  func takeOverReadsAgain() {
    let store = PreferenceStore.inMemory()
    let incoming = Preferences(store)
    incoming.shareThisMac = true
    let echo = EchoController.keyless(incoming, handingOver: true)
    let outgoing = Preferences(store)
    outgoing.shareThisMac = false
    outgoing.looks.keep(MacLook(name: "Desk"), for: "desk")
    outgoing.shared.paletteRecents = [.sendFiles]
    echo.takeOver()
    #expect(!incoming.shareThisMac)
    #expect(!echo.sharing)
    #expect(incoming.looks.look("desk").name == "Desk")
    #expect(incoming.shared.paletteRecents == [.sendFiles])
  }

  @Test("a name given in either copy while an update hands over outlasts the next one given in the other")
  func namesGivenInBoth() {
    let store = PreferenceStore.inMemory()
    let incoming = Preferences(store)
    let before = EchoController.keyless(Preferences(store))
    let after = EchoController.keyless(incoming, handingOver: true)
    before.send(.keepLook(MacLook(name: "Desk"), id: "desk"))
    after.send(.keepLook(MacLook(name: "Attic"), id: "attic"))
    before.send(.keepThisMacLook(MacLook(name: "Home")))
    after.takeOver()
    #expect(incoming.looks.look("desk").name == "Desk")
    #expect(incoming.looks.look("attic").name == "Attic")
    #expect(incoming.looks.thisDevice.name == "Home")
  }

  @Test("a name given in the new copy shows in the old one at once when the install fails and the old one goes on")
  func namesGivenBeforeAnInstallFails() {
    let store = PreferenceStore.inMemory()
    let outgoing = Preferences(store)
    let before = EchoController.keyless(outgoing)
    let after = EchoController.keyless(Preferences(store), handingOver: true)
    after.send(.keepLook(MacLook(name: "Attic"), id: "attic"))
    before.resumeAfterUpdate()
    #expect(outgoing.looks.look("attic").name == "Attic")
  }

  @Test(
    "the Macs a new copy lets in once it takes over are given the name the copy before gave this Mac last",
    .timeLimit(.minutes(1))
  )
  func sharesUnderTheLastName() async throws {
    let store = PreferenceStore.inMemory()
    let incoming = Preferences(store)
    incoming.shareThisMac = true
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.keyed(
      PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make()),
      preferences: incoming,
      serving: held.serving,
      handingOver: true
    )
    await held.ran(1)
    let service = try #require(echo.service)
    Preferences(store).looks.thisDevice = MacLook(name: "Desk")
    echo.takeOver()
    #expect(await Self.nameAsItOpens(service) == "Desk")
  }

  // The name `service` has the moment it opens to other Macs, read there before the controller's next call can come: a
  // turn of this always waits in the service's own queue, ahead of that call, and each turn reads it. `Task.yield()`
  // waits outside that queue, and on a busy Mac the call would go first.
  private static func nameAsItOpens(_ service: isolated HostService) async -> String {
    while service.closedForUpdate, !Task.isCancelled {
      let name = await Task { service.closedForUpdate ? nil : service.name }.value
      if let name {
        return name
      }
    }
    return service.name
  }
}
