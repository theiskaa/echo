import AppKit
import EchoFront
import EchoFrontTestSupport
import Testing

@testable import EchoMac

@MainActor
struct MainMenuActionsTests {
  @Test("opening or checking the main menu makes no Settings")
  func makesNoSettings() {
    let preferences = Preferences(PreferenceStore.inMemory())
    let settings = Later { SettingsController.bare(.bare(preferences)) }
    let actions = MainMenuActions(
      main: .bare(preferences),
      settings: settings,
      mainIsKey: { true },
      sheetIsKey: { false },
      checkUpdates: {},
      showWindow: {}
    )
    let menu = MainMenu.make(actions)
    for opened in menu.items.compactMap(\.submenu) {
      opened.delegate?.menuNeedsUpdate?(opened)
      for item in opened.items {
        let validation = item.target as? NSMenuItemValidation
        _ = validation?.validateMenuItem(item)
      }
    }
    actions.toggleSidebar()
    actions.settingsSend(.forward)
    #expect(settings.made == nil)
  }
}
