import AppKit
import EchoFront
import EchoFrontTestSupport
import Testing

@testable import EchoMac
@testable import EchoUI

/// Where each thing the person does in Settings goes: the window's own state, the sheet that pairs an iPhone or iPad,
/// or the app's choices, as the introduction and the banner hand them on.
@MainActor
struct SettingsControllerTests {
  private let preferences = Preferences(PreferenceStore.inMemory())
  private let handler: SettingsHandler
  private let settings: SettingsController

  init() {
    handler = SettingsHandler.bare(preferences)
    settings = SettingsController.bare(handler)
  }

  @Test("the section, the previous and next one, the search, the sidebar and this Mac's editor are Settings' own")
  func ownEvents() {
    let choices = preferences.values
    settings.send(.choose(.keyboard))
    #expect(settings.session.section == .keyboard)
    settings.send(.previous)
    #expect(settings.session.section == .picture)
    settings.send(.next)
    #expect(settings.session.section == .keyboard)
    settings.send(.search("zoom"))
    #expect(settings.session.query == "zoom")
    settings.send(.toggleSidebar)
    #expect(settings.session.sidebar == .hidden)
    settings.send(.editThisMac)
    settings.send(.editor(.name("Desk")))
    #expect(settings.session.editing?.name == "Desk")
    #expect(preferences.values == choices)
    settings.send(.editor(.save))
    #expect(settings.session.editing == nil)
    #expect(preferences.looks.thisDevice.name == "Desk")
  }

  @Test("Next Section in the title band answers the mouse, over the page that scrolls under it")
  func nextSectionAnswersMouse() throws {
    settings.send(.choose(.picture))
    let window = try #require(NSApplication.shared.windows.first { $0.delegate === settings })
    let buttons = MainLayout.sidebarRoom(.shown) + MainLayout.headerInset + Spacing.xxs
    try window.click(at: CGPoint(x: buttons + MainLayout.toggleSide * 1.5, y: WindowChrome.centreLine))
    #expect(settings.session.section == .keyboard)
  }

  @Test("turning to another section keeps this Mac's name as it shows and lets a shortcut being recorded go")
  func turnEnds() {
    settings.send(.recordShortcut)
    #expect(handler.shortcut.isRecording)
    settings.send(.editThisMac)
    settings.send(.editor(.name("Desk")))
    settings.send(.choose(.macs))
    #expect(!handler.shortcut.isRecording)
    #expect(settings.session.editing == nil)
    #expect(preferences.looks.thisDevice.name == "Desk")
  }

  @Test("the sheet's events go to the sheet that pairs an iPhone or iPad, and to nothing else")
  func pairCodeEvents() {
    let session = settings.session
    settings.send(.showPairCode)
    #expect(settings.pairCode?.session?.isShown == true)
    settings.send(.answerScan(.allow))
    settings.send(.answerScan(.deny))
    #expect(settings.pairCode?.session?.isShown == true)
    settings.send(.closePairCode)
    #expect(settings.pairCode?.session?.isShown != true)
    #expect(settings.session == session)
  }

  @Test("the app's choices go to the handler, as from the introduction, and leave Settings' own state as it was")
  func appEvents() {
    let session = settings.session
    let newMacsControl = preferences.newMacsControl
    settings.send(.newMacsControl(!newMacsControl))
    settings.send(.systemShortcuts(false))
    settings.send(.zoomToType(true))
    settings.send(.checksForUpdates(false))
    #expect(preferences.newMacsControl != newMacsControl)
    #expect(!preferences.systemShortcuts)
    #expect(preferences.zoomsToType)
    #expect(!preferences.checksForUpdates)
    #expect(settings.session == session)
  }
}
