import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings' state. Every section's page is made each time, from values already read, so turning to a section changes
/// only which page shows.
enum SettingsPresenter {
  /// The Mac's sections, in their groups in its sidebar, in order.
  static let groups: [[SettingsSection]] = [[.sharing, .macs], [.picture, .keyboard], [.about]]
  /// The Mac's sections, in its sidebar's order.
  static let sections = Array(groups.joined())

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
        .map { SettingsPage(section: section, lead: lead(section), content: $0) }
    }
    return SettingsState(
      sidebar: sidebar(session, pages: pages, facts),
      steps: SettingsStepState(
        previous: SettingsWords.previousSection,
        next: SettingsWords.nextSection,
        hasPrevious: session.previous != nil,
        hasNext: session.next != nil
      ),
      sectionTitle: session.section.title,
      pages: pages,
      windowButtons: session.windowButtons,
      pairCode: Self.pairCode(
        facts.pairCode,
        sharing: facts.sharing,
        problem: facts.problem,
        reopening: facts.handingOver ? UpdateWords.reopening : facts.reopening ? SettingsWords.reopening : nil,
        request: facts.request,
        choice: facts.choice,
        left: facts.left
      ),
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
    case .touch:
      nil
    }
  }

  private static func aboutPage(_ facts: SettingsFacts) -> AboutPageState {
    AboutPageState(
      name: MenuWords.title,
      version: AboutWords.version(facts.version.number, facts.version.build),
      note: AboutWords.note,
      checksForUpdates: facts.updates
        ? SwitchRowState(
          title: SettingsWords.checksForUpdates,
          detail: SettingsWords.checksForUpdatesDetail,
          isOn: facts.preferences.checksForUpdates,
          symbol: "arrow.triangle.2.circlepath"
        ) : nil
    )
  }

  private static func sidebar(
    _ session: SettingsSession,
    pages: [SettingsPage],
    _ facts: SettingsFacts
  ) -> SettingsSidebarState {
    let found = search(session.query, in: pages)
    return SettingsSidebarState(
      mode: session.sidebar,
      toggle: SidebarToggleState(
        show: MainWords.showSidebar,
        hide: MainWords.hideSidebar,
        keys: MenuKeys.sidebar.shown
      ),
      search: SettingsSearchState(
        query: session.query,
        prompt: SettingsWords.search,
        clear: SettingsWords.clearSearch,
        empty: SettingsWords.noResults,
        firstMatch: found.first?.first?.section
      ),
      sections: found,
      selected: session.section,
      label: SettingsWords.sections,
      version: SettingsWords.appVersion(facts.version.number)
    )
  }

  /// The sidebar's sections, in their groups: every one while nothing is searched; while something is, those whose
  /// name or whose page's names hold it, ignoring case and accents, with the names on the page that do, and no group
  /// left empty.
  ///
  /// - Parameters:
  ///   - query: What is typed.
  ///   - pages: Every section's page.
  /// - Returns: The sections, in their groups.
  static func search(_ query: String, in pages: [SettingsPage]) -> [[SettingsSectionRow]] {
    let words = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let rows = groups.map { group in
      group.compactMap { section -> SettingsSectionRow? in
        guard !words.isEmpty else {
          return SettingsSectionRow(section: section, title: section.title)
        }
        let page = pages.first { $0.section == section }
        let names = page?.content.names ?? []
        let found = names.filter { $0.localizedStandardContains(words) }
        guard section.title.localizedStandardContains(words) || !found.isEmpty else {
          return nil
        }
        return SettingsSectionRow(section: section, title: section.title, found: found)
      }
    }
    return rows.filter { !$0.isEmpty }
  }

  // What a section is for, under its title; About says nothing more than its page does.
  private static func lead(_ section: SettingsSection) -> String? {
    switch section {
    case .sharing: SettingsWords.sharingLead
    case .macs: SettingsWords.macsLead
    case .picture: SettingsWords.pictureLead
    case .keyboard: SettingsWords.keyboardLead
    case .about, .touch: nil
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
          id: mac.allowedRowID,
          name: shown,
          detail: mac.mayControl ? SettingsWords.canControl : SettingsWords.canWatch,
          symbol: look.shownIcon(own: mac.name, device: mac.device)
            .symbol,
          menuLabel: SettingsWords.more(shown),
          forgetQuestion: MacWords.forgetQuestion(shown),
          forgetDetail: SettingsWords.forgetDetail,
          forgetEvent: .forget(mac.rowID),
          sound: RememberedMac.Switch(
            title: SettingsWords.sound,
            shown: mac.mayHear == true ? SettingsWords.soundOn : SettingsWords.soundOff,
            symbol: SettingsRowSymbols.sound,
            label: SettingsWords.letHear(shown),
            isOn: mac.mayHear == true,
            row: mac.rowID
          ),
          unlock: mac.mayControl
            ? RememberedMac.Switch(
              title: SettingsWords.unlock,
              shown: mac.mayUnlock ? SettingsWords.unlockOn : SettingsWords.unlockOff,
              symbol: SettingsRowSymbols.unlock,
              label: SettingsWords.letUnlock(shown),
              isOn: mac.mayUnlock,
              row: mac.rowID
            )
            : nil
        )
      }
    let opened = macs.compactMap { mac in
      mac.address.map { address in
        RememberedMacPresenter.opened(
          mac,
          id: mac.openedRowID,
          forgets: mac.rowID,
          detail: address,
          looks: looks
        ) { shown in
          (MacWords.forgetQuestion(shown), SettingsWords.forgetOpenedDetail)
        }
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
    PicturePagePresenter.page(
      stats: (
        SettingsWords.whileWatching,
        SwitchRowState(
          title: SettingsWords.showStats,
          detail: SettingsWords.showStatsDetail,
          isOn: preferences.showStats,
          symbol: "waveform.path.ecg"
        )
      ),
      saveEnergy: (
        SwitchRowState(
          title: SettingLabelWords.saveEnergy,
          detail: SettingsWords.saveEnergyDetail,
          isOn: preferences.saveEnergy,
          symbol: SettingsRowSymbols.saveEnergy
        ),
        SettingsWords.saveEnergyNote(frames: Int(SavingRule.modeCap.rawValue))
      )
    )
  }

  /// Keyboard: the control shortcut as keys, or while it records, what to type and why the last key typed did
  /// nothing; the switch for system shortcuts, with whether Accessibility here lets them go; and Zoom to Type.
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
      footnote: accessibility ? SettingsWords.shortcutsOn(permission) : SettingsWords.shortcutsOff(permission),
      zoomToType: SwitchRowState(
        title: SettingLabelWords.zoomToType,
        detail: SettingsWords.zoomToTypeDetail,
        isOn: preferences.zoomsToType,
        symbol: SettingsRowSymbols.zoomToType
      )
    )
  }
}
