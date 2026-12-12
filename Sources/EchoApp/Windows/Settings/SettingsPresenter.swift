import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings' state, and the permission rows Setup shares. Every section's page is made each time, from values already
/// read, so turning to a section changes only which page shows.
enum SettingsPresenter {
  /// The Mac's sections, in its sidebar's order.
  static let sections: [SettingsSection] = [.sharing, .macs, .picture, .keyboard, .about]

  /// Settings.
  ///
  /// - Parameters:
  ///   - session: The window's own state: the section, the sidebar, the window buttons and this Mac's name and icon
  ///     while they are changed here.
  ///   - facts: Everything else it draws from.
  /// - Returns: What Settings draws.
  static func state(session: SettingsSession, facts: SettingsFacts) -> SettingsState {
    let pages = sections.compactMap { section in
      content(of: section, editing: session.editing, facts)
        .map { SettingsPage(section: section, title: section.title, lead: lead(section), content: $0) }
    }
    return SettingsState(
      sidebar: sidebar(session, facts),
      title: SettingsWords.title,
      sectionTitle: session.section.title,
      pages: pages,
      windowButtons: session.windowButtons,
      pairCode: Self.pairCode(facts.pairCode, sharing: facts.sharing, request: facts.request, left: facts.left),
      showsPairCode: facts.pairCode?.isShown == true
    )
  }

  // A section's page; nil for iOS's own sections, which the Mac's Settings doesn't list.
  private static func content(of section: SettingsSection, editing: MacEdit?, _ facts: SettingsFacts)
    -> SettingsContent?
  {
    switch section {
    case .sharing:
      .sharing(sharingPage(facts, editing: editing))
    case .macs:
      .macs(macsPage(macs: facts.macs, others: facts.others, looks: facts.looks))
    case .picture:
      .picture(picturePage(facts.preferences))
    case .keyboard:
      .keyboard(
        keyboardPage(
          facts.preferences,
          recording: facts.recording,
          typed: facts.typed,
          accessibility: facts.permissions[.accessibility] == true,
          macOS: facts.macOS
        )
      )
    case .about:
      .about(aboutPage(facts))
    case .general, .touch:
      nil
    }
  }

  private static func aboutPage(_ facts: SettingsFacts) -> AboutPageState {
    AboutPageState(
      name: MenuWords.title,
      version: AboutWords.version(facts.version.number, facts.version.build),
      note: SettingsWords.aboutNote,
      checksForUpdates: facts.updates
        ? SwitchRowState(
          title: SettingsWords.checksForUpdates,
          detail: SettingsWords.checksForUpdatesDetail,
          isOn: facts.preferences.checksForUpdates,
          symbol: "arrow.triangle.2.circlepath"
        ) : nil
    )
  }

  private static func sidebar(_ session: SettingsSession, _ facts: SettingsFacts) -> SettingsSidebarState {
    let thisMac = facts.looks.thisDevice
    return SettingsSidebarState(
      mode: session.sidebar,
      toggle: SidebarToggleState(
        show: MainWords.showSidebar,
        hide: MainWords.hideSidebar,
        keys: MenuKeys.sidebar.shown
      ),
      thisMac: ThisMacSummary(
        name: thisMac.shownName(own: facts.name),
        symbol: thisMac.shownIcon(own: facts.name)
          .symbol,
        status: facts.sharing ? SettingsWords.thisMacSharing : SettingsWords.thisMacNotShared,
        isSharing: facts.sharing
      ),
      sections: sections.map { SettingsSectionRow(section: $0, title: $0.title) },
      selected: session.section,
      label: SettingsWords.sections,
      version: SettingsWords.appVersion(facts.version.number)
    )
  }

  // What a section is for, under its title; About says nothing more than its page does.
  private static func lead(_ section: SettingsSection) -> String? {
    switch section {
    case .sharing: SettingsWords.sharingLead
    case .macs: SettingsWords.macsLead
    case .picture: SettingsWords.pictureLead
    case .keyboard: SettingsWords.keyboardLead
    case .about, .general, .touch: nil
    }
  }

  /// Macs: the Macs allowed to open this one, those this one opens, and the others found, each in the names and
  /// icons chosen. A Mac paired both ways is in both lists, under an identity of its own in each.
  static func macsPage(macs: [PairedMac], others: [ListedMac], looks: MacLooks) -> MacsPageState {
    let allowed = macs.filter(\.mayConnectHere)
      .map { mac in
        let look = looks.look(of: mac)
        let shown = look.shownName(own: mac.name)
        return RememberedMac(
          id: "allowed " + mac.rowID,
          name: shown,
          detail: mac.mayControl ? SettingsWords.canControl : SettingsWords.canWatch,
          symbol: look.shownIcon(own: mac.name)
            .symbol,
          forgetQuestion: MacWords.forgetQuestion(shown),
          forgetDetail: SettingsWords.forgetDetail,
          forgetEvent: .forget(mac.rowID)
        )
      }
    let opened = macs.compactMap { mac in
      mac.address.map { address in
        let look = looks.look(of: mac)
        let shown = look.shownName(own: mac.name)
        return RememberedMac(
          id: "opened " + mac.rowID,
          name: shown,
          detail: address,
          symbol: look.shownIcon(own: mac.name)
            .symbol,
          forgetQuestion: MacWords.forgetQuestion(shown),
          forgetDetail: SettingsWords.forgetOpenedDetail,
          forgetEvent: .forgetOpened(mac.rowID)
        )
      }
    }
    let found = others.map { mac in
      let look = looks.look(of: mac)
      return RememberedMac(
        id: mac.id,
        name: look.shownName(own: mac.name),
        detail: SettingsWords.otherSharing,
        symbol: look.shownIcon(own: mac.name)
          .symbol
      )
    }
    return MacsPageState(
      allowed: MacListState(
        title: SettingsWords.rememberedTitle,
        macs: allowed,
        empty: SettingsWords.noRemembered,
        footnote: SettingsWords.rememberedFootnote
      ),
      opened: MacListState(
        title: SettingsWords.openedTitle,
        macs: opened,
        empty: SettingsWords.noOpened,
        footnote: SettingsWords.openedFootnote
      ),
      others: MacListState(title: SettingsWords.othersTitle, macs: found, empty: SettingsWords.noOthers, footnote: nil),
      forget: MacWords.forget
    )
  }

  private static func picturePage(_ preferences: PreferenceValues) -> PicturePageState {
    PicturePageState(
      title: SettingsWords.whileWatching,
      showStats: SwitchRowState(
        title: SettingsWords.showStats,
        detail: SettingsWords.showStatsDetail,
        isOn: preferences.showStats,
        symbol: "waveform.path.ecg"
      )
    )
  }

  /// Keyboard: the control shortcut as keys, or while it records, what to type and why the last key typed did
  /// nothing; and the switch for system shortcuts, with whether Accessibility here lets them go.
  static func keyboardPage(
    _ preferences: PreferenceValues,
    recording: Bool,
    typed: ShortcutTyped?,
    accessibility: Bool,
    macOS: OperatingSystemVersion
  ) -> KeyboardPageState {
    let permission = Permission.accessibility.title(on: macOS)
    return KeyboardPageState(
      shortcut: ShortcutCardPresenter.card(
        preferences.controlShortcut,
        standard: .standard,
        recording: recording,
        typed: typed,
        here: .mac
      ),
      title: ShortcutWords.whileControlling,
      systemShortcuts: SwitchRowState(
        title: SettingsWords.systemShortcuts,
        detail: SettingsWords.systemShortcutsDetail,
        isOn: preferences.systemShortcuts,
        symbol: "keyboard"
      ),
      footnote: accessibility ? SettingsWords.shortcutsOn(permission) : SettingsWords.shortcutsOff(permission)
    )
  }
}
