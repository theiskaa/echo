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
  ///   - sharing: Whether this Mac is shared.
  ///   - name: This Mac's own name.
  ///   - macs: The paired Macs.
  ///   - others: The Macs found that are neither paired nor allowed here.
  ///   - looks: The names and icons shown, with this Mac's as the editor shows them while it is open.
  ///   - preferences: The person's choices.
  ///   - recording: Whether the control shortcut is being recorded.
  ///   - typed: What the last key typed while recording did.
  ///   - permissions: Whether each permission is on.
  ///   - openAtLogin: Whether Echo opens at login.
  ///   - openAtLoginFailed: Whether the last change to it didn't take.
  ///   - openAtLoginWaits: Whether it is on but waits for approval in System Settings.
  ///   - problem: What went wrong, if anything.
  ///   - reopening: Whether Echo is reopening.
  ///   - version: The app's version and build.
  ///   - updates: Whether this build can update itself.
  ///   - macOS: The version of macOS, which names the permissions.
  ///   - pairCode: What the sheet that pairs an iPhone or iPad keeps while it is up; nil when it isn't.
  ///   - request: The Mac asking to use this one now, if any, which that sheet asks about once it scanned the code.
  ///   - left: The time left to answer that request.
  /// - Returns: What Settings draws.
  static func state(
    session: SettingsSession,
    sharing: Bool,
    name: String,
    macs: [PairedMac],
    others: [ListedMac] = [],
    looks: MacLooks = MacLooks(),
    preferences: PreferenceValues,
    recording: Bool = false,
    typed: ShortcutTyped? = nil,
    permissions: [Permission: Bool],
    openAtLogin: Bool,
    openAtLoginFailed: Bool = false,
    openAtLoginWaits: Bool = false,
    problem: Problem?,
    reopening: Bool = false,
    version: (number: String, build: String),
    updates: Bool,
    macOS: OperatingSystemVersion,
    pairCode: PairCodeSession? = nil,
    request: PairingRequest? = nil,
    left: Duration = .zero
  ) -> SettingsState {
    let pages = sections.compactMap { section -> SettingsPage? in
      let content: SettingsContent? =
        switch section {
        case .sharing:
          .sharing(
            sharingPage(
              sharing: sharing,
              name: name,
              looks: looks,
              editing: session.editing,
              preferences: preferences,
              permissions: permissions,
              openAtLogin: openAtLogin,
              openAtLoginFailed: openAtLoginFailed,
              openAtLoginWaits: openAtLoginWaits,
              problem: problem,
              reopening: reopening,
              macOS: macOS
            )
          )
        case .macs:
          .macs(macsPage(macs: macs, others: others, looks: looks))
        case .picture:
          .picture(picturePage(preferences))
        case .keyboard:
          .keyboard(
            keyboardPage(
              preferences,
              recording: recording,
              typed: typed,
              accessibility: permissions[.accessibility] == true,
              macOS: macOS
            )
          )
        case .about:
          .about(
            AboutPageState(
              name: MenuWords.title,
              version: AboutWords.version(version.number, version.build),
              note: SettingsWords.aboutNote,
              checksForUpdates: updates
                ? SwitchRowState(
                  title: SettingsWords.checksForUpdates,
                  detail: SettingsWords.checksForUpdatesDetail,
                  isOn: preferences.checksForUpdates,
                  symbol: "arrow.triangle.2.circlepath"
                ) : nil
            )
          )
        // iOS's own, which the Mac's Settings doesn't list.
        case .general, .touch:
          nil
        }
      return content.map { SettingsPage(section: section, title: section.title, lead: lead(section), content: $0) }
    }
    return SettingsState(
      sidebar: SettingsSidebarState(
        mode: session.sidebar,
        toggle: SidebarToggleState(
          show: MainWords.showSidebar,
          hide: MainWords.hideSidebar,
          keys: MenuKeys.sidebar.shown
        ),
        thisMac: ThisMacSummary(
          name: looks.thisDevice.shownName(own: name),
          symbol: looks.thisDevice.shownIcon(own: name)
            .symbol,
          status: sharing ? SettingsWords.thisMacSharing : SettingsWords.thisMacNotShared,
          isSharing: sharing
        ),
        sections: sections.map { SettingsSectionRow(section: $0, title: $0.title) },
        selected: session.section,
        label: SettingsWords.sections,
        version: SettingsWords.appVersion(version.number)
      ),
      title: SettingsWords.title,
      sectionTitle: session.section.title,
      pages: pages,
      windowButtons: session.windowButtons,
      pairCode: Self.pairCode(pairCode, sharing: sharing, request: request, left: left),
      showsPairCode: pairCode?.isShown == true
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
