import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import Foundation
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

  private func window() throws -> NSWindow {
    try #require(NSApplication.shared.windows.first { $0.delegate === settings })
  }

  @Test("the section and this Mac's editor are Settings' own")
  func ownEvents() {
    let choices = preferences.values
    settings.send(.choose(.keyboard))
    #expect(settings.session.section == .keyboard)
    settings.send(.editThisMac)
    settings.send(.editor(.name("Desk")))
    #expect(settings.session.editing?.name == "Desk")
    #expect(preferences.values == choices)
    settings.send(.editor(.save))
    #expect(settings.session.editing == nil)
    #expect(preferences.looks.thisDevice.name == "Desk")
  }

  @Test("while an update has Echo closed, no permission offers Reopen, as it would do nothing")
  func noReopenWhileClosed() throws {
    let handler = SettingsHandler.bare(preferences, permissions: PermissionWatch(read: { _ in false }))
    preferences.noteAsked(.screenRecording)
    var session = SettingsSession()
    _ = session.turn(to: .permissions)
    let statuses = {
      let state = SettingsController.state(handler, session: session, pairCode: nil, left: .zero)
      guard case .permissions(let page) = state.page else {
        return [PermissionRowState.Status]()
      }
      return page.permissions.map(\.status)
    }
    let reopen = PermissionRowState.Status.reopen(SettingsWords.reopen, allow: SettingsWords.allow)
    let before = statuses()
    #expect(before.contains(reopen))
    handler.echo.shutForUpdate(true)
    let closed = statuses()
    #expect(closed.contains(.reopening(SettingsWords.reopening)))
    #expect(!closed.contains(reopen))
  }

  @Test("Back in the title band answers the mouse, over the page under it")
  func backAnswersMouse() throws {
    settings.send(.choose(.keyboard))
    let step = SettingsLayout.sidebarWidth + SettingsLayout.headerInset + SettingsLayout.stepWidth / 2
    try window()
      .click(at: CGPoint(x: step, y: WindowChrome.centreLine))
    #expect(settings.session.section == .thisMac)
  }

  @Test("this Mac at the sidebar's top opens its page, and its switch beside the name doesn't")
  func thisMacAnswersMouse() throws {
    let middle = SettingsLayout.sidebarTop + SettingsLayout.thisMacHeight / 2
    settings.send(.choose(.keyboard))
    try window()
      .click(at: CGPoint(x: SettingsLayout.sidebarWidth - SettingsLayout.sidebarInset * 3, y: middle))
    #expect(settings.session.section == .keyboard)
    try window()
      .click(at: CGPoint(x: SettingsLayout.sidebarWidth / 3, y: middle))
    #expect(settings.session.section == .thisMac)
  }

  @Test("the window is one size on every page")
  func oneSize() throws {
    let window = try window()
    for section in SettingsPresenter.sections {
      settings.send(.choose(section))
      #expect(window.frame.size == SettingsLayout.window)
    }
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

  @Test(
    "a yes on a device's card waits for the owner unless a click or key gave it, whatever it gives",
    .timeLimit(.minutes(1)),
    arguments: [SettingsEvent.letControl, SettingsEvent.letHear, SettingsEvent.letUnlock]
  )
  func yesNeedsThePerson(_ yes: @Sendable (String, Bool) -> SettingsEvent) async throws {
    let phone = PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(phone)
    let echo = EchoController.keyed(store, preferences: preferences, identity: identity)
    await eventually { !echo.macs.isEmpty }
    let (asked, ask) = AsyncStream<Void>.makeStream()
    let settings = SettingsController.bare(SettingsHandler.bare(preferences, echo: echo)) { _ in
      ask.yield()
      return false
    }
    settings.send(yes(phone.rowID, true))
    for await _ in asked {
      break
    }
    #expect([echo.controlAnswers, echo.hearAnswers, echo.unlockAnswers] == [[:], [:], [:]])
  }

  @Test("Check Now looks for an update")
  func checkNow() {
    var checks = 0
    let settings = SettingsController.bare(SettingsHandler.bare(preferences) { checks += 1 })
    settings.send(.checkForUpdates)
    #expect(checks == 1)
  }

  @Test("On, beside a permission, opens its list in System Settings and no guide")
  func changesPermission() {
    var lists: [URL] = []
    let settings = SettingsController.bare(SettingsHandler.bare(preferences, openList: { lists.append($0) }))
    for permission in Permission.allCases {
      settings.send(.changePermission(permission.rawValue))
    }
    #expect(lists == Permission.allCases.compactMap(\.settingsURL))
    #expect(preferences.guideMark == nil)
  }

  @Test("opening Local Network's list in System Settings is all Echo does about it")
  func opensLocalNetwork() {
    var lists: [URL] = []
    let settings = SettingsController.bare(SettingsHandler.bare(preferences, openList: { lists.append($0) }))
    settings.send(.openLocalNetwork)
    #expect(lists.map(\.scheme) == ["x-apple.systempreferences"])
    #expect(lists.first?.query() == "Privacy_LocalNetwork")
  }

  @Test("a question or sheet over Settings never keeps Echo from quitting")
  func sheetLetsQuit() throws {
    let window = try window()
    let sheet = NSWindow()
    #expect(sheet.preventsApplicationTerminationWhenModal)
    _ = settings.window(window, willPositionSheet: sheet, using: .zero)
    #expect(!sheet.preventsApplicationTerminationWhenModal)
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
