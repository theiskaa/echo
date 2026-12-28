import EchoFront
import EchoFrontTestSupport
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct PanelRouterTests {
  @Test("Open Echo opens Echo's own window alone, and the panel closes for it")
  func openEcho() {
    var opened: [String] = []
    let router = PanelRouter(
      echo: .keyless(Preferences(PreferenceStore.inMemory())),
      checkUpdates: { opened.append("updates") },
      open: { opened.append($0) },
      openSettings: { _ in opened.append("Settings") },
      addMac: { opened.append("Add a Device") },
      openEcho: { opened.append("Echo") },
      openPairCode: { opened.append("a code") },
      settings: { _ in opened.append("a permission") }
    )
    router.handle(.openEcho)
    #expect(opened == ["Echo"])
    #expect(PanelRouter.closesPanel(.openEcho))
  }
}
