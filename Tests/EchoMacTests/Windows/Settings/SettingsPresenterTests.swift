import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct SettingsPresenterTests {
  private let preferences = PreferenceValues.standard

  private let macOS = OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)

  private func state(_ section: SettingsSection) -> SettingsState {
    var session = SettingsSession()
    _ = session.turn(to: section)
    return SettingsPresenter.state(session: session, facts: facts())
  }

  private func facts(
    problem: Problem? = nil,
    openAtLoginFailed: Bool = false,
    openAtLoginWaits: Bool = false,
    handingOver: Bool = false,
    reopening: Bool = false,
    shared: Bool = true,
    permissions: [Permission: Bool] = [:],
    updates: Bool = false
  ) -> SettingsFacts {
    var facts = SettingsFacts(
      sharing: shared,
      name: "Home",
      macs: [],
      preferences: preferences,
      permissions: permissions,
      openAtLogin: false,
      openAtLoginFailed: openAtLoginFailed,
      openAtLoginWaits: openAtLoginWaits,
      problem: problem,
      version: "1.0",
      updates: updates,
      macOS: macOS
    )
    facts.handingOver = handingOver
    facts.reopening = reopening
    return facts
  }

  private static func paired(_ name: String, letIn: Bool) -> PairedMac {
    PairedMac(name: name, address: nil, key: .sample(name), mayConnectHere: letIn, mayControl: true, device: nil)
  }

  private func thisMac(_ facts: SettingsFacts) -> ThisMacPageState {
    SettingsPresenter.thisMacPage(facts, editing: nil)
  }

  private func sidebar(_ facts: SettingsFacts) -> SettingsSidebarState {
    SettingsPresenter.state(session: SettingsSession(), facts: facts).sidebar
  }

  private func keyboard(
    accessibility: Bool = false,
    macOS: OperatingSystemVersion? = nil,
    shortcut: ControlShortcut = .standard,
    recording: Bool = false,
    typed: ShortcutTyped? = nil
  ) -> KeyboardPageState {
    var preferences = preferences
    preferences.controlShortcut = shortcut
    return SettingsPresenter.keyboardPage(
      preferences,
      recording: recording,
      typed: typed,
      accessibility: accessibility,
      macOS: macOS ?? self.macOS
    )
  }

  @Test("under this Mac's name in the sidebar it says whether it is shared, beside the switch that says so too")
  func standing() {
    let on = sidebar(facts()).share
    #expect(on.detail == "Sharing is on")
    #expect(on.isOn)
    let off = sidebar(facts(shared: false)).share
    #expect(off.detail == "Sharing is off")
    #expect(!off.isOn)
  }

  @Test("while something is wrong the sidebar says so under this Mac's name, whichever page shows")
  func standingWithAProblem() {
    let failed = sidebar(facts(problem: .link(.cantListen), shared: false))
    #expect(failed.share.detail == SettingsWords.problem)
    #expect(failed.hasProblem)
    #expect(!sidebar(facts()).hasProblem)
  }

  @Test("a Reopen that failed says so on Permissions, where Reopen is, and no other problem shows there")
  func reopenFailed() {
    #expect(SettingsPresenter.permissionsPage(facts(problem: .reopenFailed)).problem?.text == MenuWords.reopenFailed)
    #expect(SettingsPresenter.permissionsPage(facts(problem: .link(.cantListen))).problem == nil)
  }

  @Test("while an install hands sharing over, neither switch that shares can be changed, and both say Echo is updating")
  func handingOver() {
    #expect(thisMac(facts()).share.isEnabled)
    let updating = facts(handingOver: true)
    for share in [thisMac(updating).share, sidebar(updating).share] {
      #expect(!share.isEnabled)
      #expect(share.isOn)
    }
    #expect([thisMac(updating).share.detail, sidebar(updating).share.detail] == [UpdateWords.reopening, "Updating…"])
  }

  @Test("Permissions in the sidebar says Echo needs one only while macOS says one is off, or refuses the picture")
  func needsPermission() {
    let waits = { (facts: SettingsFacts) in
      sidebar(facts).groups
        .flatMap(\.self)
        .filter { $0.value != nil }
        .map(\.section)
    }
    let allowed: [Permission: Bool] = [.screenRecording: true, .accessibility: true]
    #expect(waits(facts()) == [])
    #expect(waits(facts(permissions: allowed)) == [])
    #expect(waits(facts(permissions: [.screenRecording: true, .accessibility: false])) == [.permissions])
    var refused = facts(permissions: allowed)
    refused.pictureBlocked = true
    #expect(waits(refused) == [.permissions])
    // A Mac that isn't shared shows nobody its screen.
    let unseen: [Permission: Bool] = [.screenRecording: false, .accessibility: true]
    #expect(waits(facts(permissions: unseen)) == [.permissions])
    #expect(waits(facts(shared: false, permissions: unseen)) == [])
  }

  @Test("the sidebar lists the Mac's sections, not iOS's own, and the chosen one's page shows under its name")
  func pages() {
    for section in SettingsPresenter.sections {
      let state = state(section)
      #expect(state.sidebar.groups == [[.general, .macs], [.picture, .keyboard], [.permissions]].map(rows))
      #expect(state.sidebar.selected == section)
      #expect(state.header.title == (section == .thisMac ? "Home" : section.title))
      let isItsPage =
        switch (section, state.page) {
        case (.thisMac, .thisMac), (.general, .general), (.macs, .macs), (.picture, .picture), (.keyboard, .keyboard),
          (.permissions, .permissions):
          true
        default:
          false
        }
      #expect(isItsPage, "\(section) shows another section’s page")
    }
  }

  private func rows(_ sections: [SettingsSection]) -> [SettingsSectionRow] {
    sections.map { SettingsSectionRow(section: $0, title: $0.title) }
  }

  @Test("the Mac's Picture page has its stats switch, then Save Energy with what it does and the frames it saves")
  func picturePage() {
    guard case .picture(let picture) = state(.picture).page else {
      Issue.record("Picture shows another section's page")
      return
    }
    #expect(
      picture.showStats
        == SwitchRowState(title: SettingsWords.showStats, detail: SettingsWords.showStatsDetail, isOn: false)
    )
    #expect(
      picture.saveEnergy
        == SwitchRowState(
          title: "Save Energy",
          detail: "Up to 30 frames a second in Low Power Mode or Low Data Mode.",
          isOn: true,
          symbol: SettingsRowSymbols.saveEnergy,
          tint: .green
        )
    )
    #expect([picture.usualFrames, picture.savedFrames] == ["60", "30 a second"])
    #expect(picture.saveEnergyNote == "If this Mac gets warm, Echo slows the picture even with Save Energy off.")
  }

  @Test("under this Mac's name on its page it says how many paired devices can open it, and none while not shared")
  func standingLine() {
    let lets = { (names: [String]) in
      var shared = facts()
      shared.macs = names.map { Self.paired($0, letIn: true) } + [Self.paired("Attic", letIn: false)]
      return thisMac(shared)
    }
    #expect(lets([]).standingLine == "Sharing is on · No device can open it without asking")
    #expect(lets(["Office"]).standingLine == "Sharing is on · 1 device can open it")
    #expect(lets(["Office", "Studio"]).standingLine == "Sharing is on · 2 devices can open it")
    #expect(lets(["Office"]).standing == .shared)
    var off = facts(shared: false)
    off.macs = [Self.paired("Office", letIn: true)]
    #expect(thisMac(off).standingLine == "Sharing is off · No device can open it")
    #expect(thisMac(off).standing == .notShared)
  }

  @Test("with a problem the line under this Mac's name says so in place of the count, and an install says Updating…")
  func standingLineWithAProblem() {
    let failed = thisMac(facts(problem: .link(.cantListen), shared: false))
    #expect(failed.standingLine == "Sharing is off · There is a problem")
    #expect(failed.standing == .problem)
    #expect(failed.shareProblem != nil)
    #expect(thisMac(facts(problem: .link(.overfull))).standingLine == "Sharing is on · There is a problem")
    #expect(thisMac(facts(handingOver: true)).standingLine == "Updating…")
  }

  @Test("how a permission is turned on shows only while one offers Allow…, in the steps true of both")
  func turnOnSteps() {
    let steps = { (facts: SettingsFacts) in SettingsPresenter.permissionsPage(facts).steps }
    let allowed: [Permission: Bool] = [.screenRecording: true, .accessibility: true]
    #expect(steps(facts(permissions: allowed)) == [])
    var refused = facts(permissions: allowed)
    refused.pictureBlocked = true
    #expect(steps(refused) == [])
    var turnedDown = facts(permissions: [.screenRecording: false, .accessibility: true])
    turnedDown.preferences.asked = [.screenRecording]
    #expect(steps(turnedDown).count == 3)
    #expect(
      steps(facts(permissions: [.screenRecording: true, .accessibility: false])) == [
        "Click Allow… on its card", "Drag Echo into the list in System Settings", "Make sure Echo’s switch is on",
      ]
    )
  }

  @Test("this Mac shows the name chosen for it and the icon that suggests, on its page and in the sidebar")
  func chosenLook() {
    var named = facts()
    named.looks.thisDevice = MacLook(name: "Studio")
    let page = thisMac(named)
    let sidebar = sidebar(named)
    #expect([page.name, sidebar.name] == ["Studio", "Studio"])
    #expect([page.symbol, sidebar.symbol] == Array(repeating: MacIcon.macStudio.symbol, count: 2))
  }

  @Test("while Echo can't read this Mac's key, which its name comes with, it is called This Mac")
  func nameless() {
    var keyless = facts()
    keyless.name = ""
    #expect([thisMac(keyless).name, sidebar(keyless).name] == ["This Mac", "This Mac"])
  }

  private func row(_ permission: Permission, on: Bool, asked: Bool, reopening: Bool = false) -> PermissionRowState {
    SettingsPresenter.row(permission, on: on, asked: asked, pictureBlocked: false, reopening: reopening, macOS: macOS)
  }

  @Test("a permission off offers Allow…, asked before or not, with Reopen beside it for Screen Recording once asked")
  func permissionRows() {
    #expect(row(.accessibility, on: true, asked: true).isOn)
    #expect(row(.accessibility, on: false, asked: false).status == .allow(SettingsWords.allow))
    #expect(row(.accessibility, on: false, asked: true).status == .allow(SettingsWords.allow))
    #expect(row(.screenRecording, on: false, asked: false).status == .allow(SettingsWords.allow))
    let recording = row(.screenRecording, on: false, asked: true)
    #expect(recording.status == .reopen(SettingsWords.reopen, allow: SettingsWords.allow))
    let reopening = row(.screenRecording, on: false, asked: true, reopening: true)
    #expect(reopening.status == .reopening(SettingsWords.reopening))
  }

  @Test("Screen Recording on, yet refused until Echo reopens, says what the sidebar says, with Reopen alone")
  func refusedPicture() {
    let rows = { (reopening: Bool) in
      var refused = facts(reopening: reopening, permissions: [.screenRecording: true, .accessibility: true])
      refused.pictureBlocked = true
      return SettingsPresenter.permissionsPage(refused).permissions
    }
    let refused = rows(false)
    #expect(
      refused.map(\.status) == [
        .reopen(SettingsWords.reopen, allow: nil),
        .on(SettingsWords.on, change: SettingsWords.changeInSystemSettings),
      ]
    )
    #expect(refused.first?.detail == "\(MainWords.cantBeSeen). \(MainWords.reopenToFix)")
    #expect(refused.map(\.isWarning) == [true, false])
    #expect(rows(true).first?.status == .reopening(SettingsWords.reopening))
  }

  @Test("a permission turned down says Off in one line, with the rare fix as a hint")
  func turnedDown() {
    let recording = row(.screenRecording, on: false, asked: true)
    #expect(recording.detail == SettingsWords.offReopen)
    #expect(recording.hint == SettingsWords.alreadyOn)
    #expect(recording.isWarning)
    let accessibility = row(.accessibility, on: false, asked: true)
    #expect(accessibility.detail == SettingsWords.off)
    #expect(accessibility.hint == SettingsWords.alreadyOn)
    let unasked = row(.accessibility, on: false, asked: false)
    #expect(unasked.detail == SettingsWords.accessibilityDetail)
    #expect(unasked.hint == nil)
    #expect(!unasked.isWarning)
    #expect(row(.accessibility, on: true, asked: true).hint == nil)
  }

  @Test(
    "sharing that couldn't start is its own row under the switch, with Try Again, or Reopen where only that lets it; another problem has no action"
  )
  func shareProblem() {
    let row = { (problem: Problem?, reopening: Bool) in
      thisMac(facts(problem: problem, reopening: reopening)).shareProblem
    }
    #expect(row(nil, false) == nil)
    #expect(
      row(.link(.cantListen), false)
        == WarningRowState(
          text: SettingsWords.sharingCouldntStart,
          action: RowAction(title: SettingsWords.tryAgain, event: .share(true))
        )
    )
    #expect(row(.link(.overfull), false)?.action == RowAction(title: SettingsWords.reopen, event: .reopen))
    #expect(row(.link(.overfull), true) == WarningRowState(text: SettingsWords.reopening, action: nil))
    let unsaved = Problem.link(.pairedMacsUnsaved)
    #expect(row(unsaved, false) == WarningRowState(text: unsaved.description, action: nil))
  }

  @Test("Open at login waiting for approval says Echo won't open at login yet, with Open Login Items")
  func openAtLoginWaits() {
    #expect(
      SettingsPresenter.generalPage(facts(openAtLoginWaits: true)).openAtLoginProblem
        == WarningRowState(
          text: SettingsWords.loginWaits,
          action: RowAction(title: SettingsWords.openLoginItems, event: .openLoginItems)
        )
    )
  }

  @Test("a refused change says what fixes it before a wait for approval does")
  func openAtLoginRefusedFirst() {
    let both = SettingsPresenter.generalPage(facts(openAtLoginFailed: true, openAtLoginWaits: true))
    #expect(both.openAtLoginProblem?.text == SettingsWords.needsApplications)
  }

  @Test("Open at login that failed says to move Echo to Applications, with Show in Finder")
  func openAtLoginFailed() {
    #expect(SettingsPresenter.generalPage(facts()).openAtLoginProblem == nil)
    let failed = SettingsPresenter.generalPage(facts(openAtLoginFailed: true))
    #expect(failed.openAtLogin.detail == SettingsWords.openAtLoginDetail)
    #expect(
      failed.openAtLoginProblem
        == WarningRowState(
          text: SettingsWords.needsApplications,
          action: RowAction(title: SettingsWords.showInFinder, event: .showInFinder)
        )
    )
  }

  @Test("Keyboard starts with Start in Control and what it does, off unless the person turned it on")
  func startInControl() {
    #expect(
      keyboard().startInControl
        == SwitchRowState(
          title: "Start in Control",
          detail: "Take control as soon as a device opens, when it lets you.",
          isOn: false
        )
    )
    var on = preferences
    on.startsInControl = true
    let page = SettingsPresenter.keyboardPage(on, recording: false, typed: nil, accessibility: true, macOS: macOS)
    #expect(page.startInControl.isOn)
  }

  @Test("Keyboard has Zoom to Type under system shortcuts, off unless the person turned it on")
  func zoomToType() {
    #expect(
      keyboard().zoomToType
        == SwitchRowState(
          title: "Zoom to Type",
          detail: "Typing zooms in where the other device’s text is too small to read.",
          isOn: false
        )
    )
    var on = preferences
    on.zoomsToType = true
    let page = SettingsPresenter.keyboardPage(on, recording: false, typed: nil, accessibility: true, macOS: macOS)
    #expect(page.zoomToType.isOn)
  }

  @Test("system shortcuts that are on say they wait for Accessibility, in System Settings' name, and offer to allow it")
  func shortcutsWait() {
    let next = OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)
    #expect(keyboard(accessibility: true).systemShortcutsProblem == nil)
    let problem = keyboard(accessibility: false).systemShortcutsProblem
    #expect(problem?.text == SettingsWords.shortcutsOff(SettingsWords.accessibility))
    #expect(problem?.action?.event == .allow(Permission.accessibility.rawValue))
    #expect(
      keyboard(accessibility: false, macOS: next).systemShortcutsProblem?.text
        == SettingsWords.shortcutsOff(SettingsWords.deviceControl)
    )
    var off = preferences
    off.systemShortcuts = false
    let page = SettingsPresenter.keyboardPage(off, recording: false, typed: nil, accessibility: false, macOS: macOS)
    #expect(page.systemShortcutsProblem == nil)
  }

  @Test(
    "the control shortcut shows a key for each modifier and its key, offers ⌘Esc back, and says why a key did nothing"
  )
  func shortcutRow() {
    let chosen = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])
    #expect(keyboard().shortcut.keys == ["⌘", "Esc"])
    #expect(keyboard().shortcut.spoken == "⌘Esc")
    #expect(keyboard().shortcut.reset == nil)
    #expect(keyboard().shortcut.change == "Change…")
    #expect(keyboard(shortcut: chosen).shortcut.keys == ["⌃", "⌥", "C"])
    #expect(keyboard(shortcut: chosen).shortcut.reset == ShortcutWords.useShortcut("⌘Esc"))
    let waiting = keyboard(shortcut: chosen, recording: true).shortcut
    #expect(waiting.keys == [ShortcutWords.typeShortcut])
    #expect(waiting.detail == ShortcutWords.typeShortcutDetail)
    #expect(waiting.change == ShortcutWords.cancel)
    #expect(waiting.reset == nil)
    let tab = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
    let refused = keyboard(recording: true, typed: .refused(tab, .systemKeeps)).shortcut
    #expect(refused.detail == ShortcutWords.refused(.systemKeeps, keys: "⌘⇥", here: .mac))
    #expect(keyboard(recording: true, typed: .typesNothing).shortcut.detail == ShortcutWords.typesNothing)
  }

  @Test("General says Echo's version, and offers Check Now and the switch for updates only where it can update itself")
  func updates() {
    let page = SettingsPresenter.generalPage(facts(updates: true))
    #expect(page.version == "Echo 1.0")
    #expect(page.check == "Check Now")
    #expect(page.checksForUpdates?.isOn == preferences.checksForUpdates)
    #expect(page.updatesNote != nil)
    let bare = SettingsPresenter.generalPage(facts())
    #expect([bare.check, bare.updatesNote] == [nil, nil])
    #expect(bare.checksForUpdates == nil)
  }
}
