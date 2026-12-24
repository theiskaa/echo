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

  private func state(
    _ section: SettingsSection,
    query: String = "",
    sharing: Bool = true,
    macs: [PairedMac] = [],
    looks: MacLooks = MacLooks(),
    updates: Bool = false
  ) -> SettingsState {
    SettingsPresenter.state(
      session: SettingsSession(section: section, query: query),
      facts: SettingsFacts(
        sharing: sharing,
        name: "Home",
        macs: macs,
        looks: looks,
        preferences: preferences,
        permissions: [:],
        openAtLogin: false,
        version: ("1.0", "1"),
        updates: updates,
        macOS: macOS
      )
    )
  }

  private func sharing(
    problem: Problem? = nil,
    openAtLoginFailed: Bool = false,
    openAtLoginWaits: Bool = false,
    handingOver: Bool = false,
    reopening: Bool = false,
    canLook: Bool = true
  ) -> SharingPageState {
    var facts = SettingsFacts(
      sharing: true,
      name: "Home",
      macs: [],
      preferences: preferences,
      permissions: [:],
      openAtLogin: false,
      openAtLoginFailed: openAtLoginFailed,
      openAtLoginWaits: openAtLoginWaits,
      problem: problem,
      version: ("1.0", "1"),
      updates: false,
      macOS: macOS
    )
    facts.handingOver = handingOver
    facts.reopening = reopening
    facts.canLook = canLook
    return SettingsPresenter.sharingPage(facts, editing: nil)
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

  @Test(
    "while an install hands sharing over, Settings' switch can't be changed and says Echo is updating, nor a code asked"
  )
  func handingOver() {
    #expect(sharing().share.isEnabled)
    #expect(sharing().pairCode?.isEnabled == true)
    let page = sharing(handingOver: true)
    #expect(page.pairCode?.isEnabled == false)
    #expect(sharing(canLook: false).pairCode?.isEnabled == false)
    let share = page.share
    #expect(!share.isEnabled)
    #expect(share.isOn)
    #expect(share.detail == UpdateWords.reopening)
  }

  @Test(
    "every section of the Mac's is made, in the sidebar's order, iOS's own not among them, and the chosen one is named"
  )
  func pages() {
    let macs = state(.macs)
    let sections: [SettingsSection] = [.sharing, .macs, .picture, .keyboard, .about]
    #expect(macs.pages.map(\.section) == sections)
    let listed = macs.sidebar.sections.joined()
    #expect(listed.map(\.section) == sections)
    #expect(macs.sidebar.selected == .macs)
    #expect(macs.sectionTitle == SettingsSection.macs.title)
    #expect(macs.pages.first { $0.section == .about }?.lead == nil)
  }

  @Test("the Mac's Picture page has its stats switch, then Save Energy with what it does under it")
  func picturePage() {
    let pages = state(.picture).pages
    guard case .picture(let picture) = pages.first(where: { $0.section == .picture })?.content else {
      Issue.record("the Mac's Settings has no Picture page")
      return
    }
    #expect(picture.showStats != nil)
    #expect(
      picture.saveEnergy
        == SwitchRowState(
          title: "Save Energy",
          detail: "Fewer frames in Low Power Mode or Low Data Mode.",
          isOn: true,
          symbol: SettingsRowSymbols.saveEnergy
        )
    )
    #expect(
      picture.saveEnergyNote
        == """
        In Low Power Mode or Low Data Mode, the other Mac's picture shows up to 30 frames a second, and in Low Data \
        Mode its sound takes less data. If this Mac gets warm, Echo slows the picture even with Save Energy off.
        """
    )
    #expect(picture.title == SettingsWords.whileWatching)
    #expect(
      picture.showStats
        == SwitchRowState(
          title: SettingsWords.showStats,
          detail: SettingsWords.showStatsDetail,
          isOn: false,
          symbol: "waveform.path.ecg"
        )
    )
  }

  @Test("the sidebar lists Sharing with Macs, Picture with Keyboard, and About alone")
  func sidebarGroups() {
    let groups = state(.about).sidebar.sections
    #expect(groups.map { $0.map(\.section) } == [[.sharing, .macs], [.picture, .keyboard], [.about]])
  }

  @Test("a search lists the sections whose name or page's names hold it, ignoring case and accents, with what it found")
  func search() {
    let sidebar = state(.sharing, query: "  SHÓW ").sidebar
    #expect(sidebar.sections.map { $0.map(\.section) } == [[.picture]])
    let found = sidebar.sections.joined()
    #expect(found.map(\.found) == [[SettingsWords.showStats]])
    #expect(sidebar.search.query == "  SHÓW ")
    #expect(sidebar.search.firstMatch == .picture)
  }

  @Test("a section found by its name is listed with the names on its page that hold the search too")
  func searchBySectionName() {
    let sidebar = state(.sharing, query: "key").sidebar
    #expect(sidebar.sections.map { $0.map(\.section) } == [[.keyboard]])
    let found = sidebar.sections.joined()
    #expect(found.map(\.found) == [[]])
  }

  @Test("a search nothing holds lists no section and has nothing for Return to open")
  func searchFindsNothing() {
    let sidebar = state(.sharing, query: "zebra").sidebar
    #expect(sidebar.sections.isEmpty)
    #expect(sidebar.search.firstMatch == nil)
    #expect(sidebar.search.empty == SettingsWords.noResults)
  }

  @Test("with nothing searched every section is listed, with nothing found under it")
  func searchEmpty() {
    let sidebar = state(.sharing, query: " ").sidebar
    let listed = sidebar.sections.joined()
    #expect(listed.count == 5)
    #expect(listed.allSatisfy { $0.found.isEmpty })
  }

  @Test("the previous section's button is offered below the first section and the next one above the last")
  func steps() {
    let first = state(.sharing).steps
    #expect(!first.hasPrevious)
    #expect(first.hasNext)
    let between = state(.picture).steps
    #expect(between.hasPrevious)
    #expect(between.hasNext)
    let last = state(.about).steps
    #expect(last.hasPrevious)
    #expect(!last.hasNext)
  }

  @Test("this Mac's panel uses the name chosen for it, and the icon that name suggests")
  func chosenLook() {
    var looks = MacLooks()
    looks.thisDevice = MacLook(name: "Studio")
    guard case .sharing(let page) = state(.sharing, looks: looks).pages.first?.content else {
      Issue.record("Sharing shows another section's page")
      return
    }
    #expect(page.name == "Studio")
    #expect(page.symbol == MacIcon.macStudio.symbol)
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
      var facts = SettingsFacts(
        sharing: true,
        name: "Home",
        macs: [],
        preferences: preferences,
        permissions: [.screenRecording: true, .accessibility: true],
        openAtLogin: false,
        version: ("1.0", "1"),
        updates: false,
        macOS: macOS
      )
      facts.pictureBlocked = true
      facts.reopening = reopening
      return SettingsPresenter.sharingPage(facts, editing: nil).permissions
    }
    let refused = rows(false)
    #expect(refused.map(\.status) == [.reopen(SettingsWords.reopen, allow: nil), .on(SettingsWords.on)])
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
    #expect(sharing().shareProblem == nil)
    let cantListen = sharing(problem: .link(.cantListen))
    #expect(cantListen.share.detail == SettingsWords.shareDetail)
    #expect(
      cantListen.shareProblem
        == WarningRowState(
          text: SettingsWords.sharingCouldntStart,
          action: RowAction(title: SettingsWords.tryAgain, event: .share(true))
        )
    )
    let reopen = RowAction(title: SettingsWords.reopen, event: .reopen)
    #expect(sharing(problem: .link(.overfull)).shareProblem?.action == reopen)
    let reopening = sharing(problem: .link(.overfull), reopening: true).shareProblem
    #expect(reopening == WarningRowState(text: SettingsWords.reopening, action: nil))
    let unsaved = sharing(problem: .link(.pairedMacsUnsaved))
    #expect(unsaved.shareProblem == WarningRowState(text: Problem.link(.pairedMacsUnsaved).description, action: nil))
  }

  @Test("Open at login waiting for approval says Echo won't open at login yet, with Open Login Items")
  func openAtLoginWaits() {
    #expect(
      sharing(openAtLoginWaits: true).openAtLoginProblem
        == WarningRowState(
          text: SettingsWords.loginWaits,
          action: RowAction(title: SettingsWords.openLoginItems, event: .openLoginItems)
        )
    )
  }

  @Test("a refused change says what fixes it before a wait for approval does")
  func openAtLoginRefusedFirst() {
    let both = sharing(openAtLoginFailed: true, openAtLoginWaits: true)
    #expect(both.openAtLoginProblem?.text == SettingsWords.needsApplications)
  }

  @Test("Open at login that failed says Echo needs to be in Applications, with Show in Finder")
  func openAtLoginFailed() {
    #expect(sharing().openAtLoginProblem == nil)
    let failed = sharing(openAtLoginFailed: true)
    #expect(failed.openAtLogin.detail == SettingsWords.openAtLoginDetail)
    #expect(
      failed.openAtLoginProblem
        == WarningRowState(
          text: SettingsWords.needsApplications,
          action: RowAction(title: SettingsWords.showInFinder, event: .showInFinder)
        )
    )
  }

  @Test("Keyboard has Zoom to Type in a group of its own, off unless the person turned it on, found by its name")
  func zoomToType() {
    #expect(
      keyboard().zoomToType
        == SwitchRowState(
          title: "Zoom to Type",
          detail: "Where the other Mac's text is too small to read, typing zooms in on where you type.",
          isOn: false,
          symbol: SettingsRowSymbols.zoomToType
        )
    )
    var on = preferences
    on.zoomsToType = true
    let page = SettingsPresenter.keyboardPage(on, recording: false, typed: nil, accessibility: true, macOS: macOS)
    #expect(page.zoomToType?.isOn == true)
    let sidebar = state(.keyboard, query: "zoom").sidebar
    let found = sidebar.sections.joined()
    #expect(found.map(\.section) == [.keyboard])
    #expect(found.first?.found == ["Zoom to Type"])
  }

  @Test("the keyboard's footnote says whether Accessibility here lets system shortcuts go, in System Settings' name")
  func keyboardFootnote() {
    let next = OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)
    #expect(keyboard(accessibility: true).footnote == SettingsWords.shortcutsOn(SettingsWords.accessibility))
    #expect(
      keyboard(accessibility: false, macOS: next).footnote == SettingsWords.shortcutsOff(SettingsWords.deviceControl)
    )
  }

  @Test(
    "the control shortcut shows a key for each modifier and its key, offers ⌘Esc back, and says why a key did nothing"
  )
  func shortcutCard() {
    let chosen = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])
    #expect(keyboard().shortcut.keys == ["⌘", "Esc"])
    #expect(keyboard().shortcut.spoken == "⌘Esc")
    #expect(keyboard().shortcut.reset == nil)
    #expect(keyboard().shortcut.change == ShortcutWords.changeShortcut)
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

  @Test("About offers the switch for checking for updates only in a build that can update itself")
  func updatesSwitch() {
    func about(updates: Bool) -> AboutPageState? {
      let page = state(.about, updates: updates)
        .pages
        .first { $0.section == .about }
      guard case .about(let about) = page?.content else { return nil }
      return about
    }
    #expect(about(updates: true)?.checksForUpdates?.isOn == preferences.checksForUpdates)
    #expect(about(updates: false)?.checksForUpdates == nil)
  }
}
