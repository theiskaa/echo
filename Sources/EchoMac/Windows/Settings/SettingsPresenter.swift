import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings' state: the sidebar, the title band, and the chosen section's page.
enum SettingsPresenter {
  /// The sections under this Mac in the sidebar, in the groups they stand in.
  static let groups: [[SettingsSection]] = [[.general, .macs], [.picture, .keyboard], [.permissions]]
  /// Every section of the Mac's, in the sidebar's order, this Mac first.
  static let sections = [.thisMac] + groups.flatMap(\.self)

  /// Settings.
  ///
  /// - Parameters:
  ///   - session: The window's own state: the section, the ones to go back and forward to, and this Mac's name and icon
  ///     while they are changed here.
  ///   - facts: Everything else it draws from.
  /// - Returns: What Settings draws.
  static func state(session: SettingsSession, facts: SettingsFacts) -> SettingsState {
    let sidebar = sidebar(selected: session.section, facts)
    return SettingsState(
      sidebar: sidebar,
      header: SettingsHeaderState(
        title: session.section == .thisMac ? sidebar.name : session.section.title,
        back: SettingsWords.back,
        forward: SettingsWords.forward,
        canGoBack: session.canGoBack,
        canGoForward: session.canGoForward
      ),
      page: page(of: session.section, editing: session.editing, facts),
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

  private static func sidebar(selected: SettingsSection, _ facts: SettingsFacts) -> SettingsSidebarState {
    var share = share(facts, detail: facts.sharing ? SettingsWords.isShared : SettingsWords.notShared)
    if facts.handingOver {
      share.detail = SettingsWords.updating
    } else if facts.problem != nil {
      share.detail = SettingsWords.problem
    }
    return SettingsSidebarState(
      name: thisMacName(facts),
      symbol: facts.looks.thisDevice.shownIcon(own: facts.name, device: .mac)
        .symbol,
      share: share,
      hasProblem: facts.problem != nil,
      groups: groups.map { group in
        group.map { section in
          SettingsSectionRow(
            section: section,
            title: section.title,
            value: section == .permissions && needsPermission(facts) ? SettingsWords.needsPermission : nil
          )
        }
      },
      selected: selected,
      label: SettingsWords.sections
    )
  }

  // Whether a permission this Mac needs is off, or on and refused until Echo reopens. One macOS hasn't answered for yet
  // isn't.
  private static func needsPermission(_ facts: SettingsFacts) -> Bool {
    let needed = Permission.needed(sharing: facts.sharing)
    return needed.contains { permission in
      facts.permissions[permission].map { !$0 || permission.isRefused(pictureBlocked: facts.pictureBlocked) } ?? false
    }
  }

  // A section's page. Touch and full screen are iOS's own and aren't in the sidebar, so nothing here turns to them.
  private static func page(of section: SettingsSection, editing: MacEdit?, _ facts: SettingsFacts) -> SettingsContent {
    switch section {
    case .thisMac, .touch, .fullScreen:
      .thisMac(thisMacPage(facts, editing: editing))
    case .general:
      .general(generalPage(facts))
    case .macs:
      .macs(macsPage(facts))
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
    case .permissions:
      .permissions(permissionsPage(facts))
    }
  }

  /// General: Echo's version, with Check Now and the switch for updates in a build that can update itself, the
  /// status colour with where it shows, and Open at login with any problem under it.
  ///
  /// - Parameter facts: What Settings draws from.
  /// - Returns: The page.
  static func generalPage(_ facts: SettingsFacts) -> GeneralPageState {
    GeneralPageState(
      version: SettingsWords.version(facts.version),
      note: SettingsWords.noServers,
      check: facts.updates ? SettingsWords.checkNow : nil,
      checksForUpdates: facts.updates
        ? SwitchRowState(
          title: SettingsWords.checksForUpdates,
          detail: nil,
          isOn: facts.preferences.checksForUpdates
        ) : nil,
      updatesNote: facts.updates ? SettingsWords.updatesNote : nil,
      statusColor: StatusColorState(
        title: SettingsWords.statusColor,
        places: StatusColorPlacesState(
          menuBar: SettingsWords.inMenuBar,
          controlled: SettingsWords.controlledMac,
          watch: SettingsWords.watch,
          control: SettingsWords.control,
          mode: SettingsWords.watchOrControl,
          device: SettingsWords.sampleDevice,
          deviceSymbol: MacIcon.iPhone.symbol,
          inUse: SettingsWords.whoIsUsing,
          spoken: SettingsWords.statusColorSpoken
        ),
        choices: StatusColor.allCases.map { color in
          .init(color: color, name: SettingsWords.shortName(of: color), title: SettingsWords.name(of: color))
        },
        chosen: facts.preferences.statusColor
      ),
      startupTitle: SettingsWords.startup,
      openAtLogin: SwitchRowState(
        title: SettingsWords.openAtLogin,
        detail: SettingsWords.openAtLoginDetail,
        isOn: facts.openAtLogin
      ),
      openAtLoginProblem: loginProblem(failed: facts.openAtLoginFailed, waits: facts.openAtLoginWaits)
    )
  }

  /// What keeps Open at login from working, as its own row under the switch: a change macOS refused, mostly for a copy
  /// run from outside Applications, or one that waits for approval in Login Items.
  static func loginProblem(failed: Bool, waits: Bool) -> WarningRowState? {
    if failed {
      WarningRowState(
        text: SettingsWords.needsApplications,
        action: RowAction(title: SettingsWords.showInFinder, event: .showInFinder)
      )
    } else if waits {
      WarningRowState(
        text: SettingsWords.loginWaits,
        action: RowAction(title: SettingsWords.openLoginItems, event: .openLoginItems)
      )
    } else {
      nil
    }
  }

  // Picture: the stats as they look, over their switch, and Save Energy with the most frames a second without it and
  // with it, as the rule that saves has them.
  private static func picturePage(_ preferences: PreferenceValues) -> PicturePageState {
    PicturePageState(
      stats: ViewerPresenter.sampleStats,
      showStats: SwitchRowState(
        title: SettingsWords.showStats,
        detail: SettingsWords.showStatsDetail,
        isOn: preferences.showStats
      ),
      energyTitle: SettingsWords.energy,
      saveEnergy: SwitchRowState(
        title: SettingLabelWords.saveEnergy,
        detail: SettingsWords.saveEnergyDetail(frames: Int(SavingRule.modeCap.rawValue)),
        isOn: preferences.saveEnergy,
        symbol: SettingsRowSymbols.saveEnergy,
        tint: .green
      ),
      usualFrames: Int(SavingRule.usualCap.rawValue)
        .formatted(),
      savedFrames: ViewerWords.perSecond(Int(SavingRule.modeCap.rawValue)),
      saveEnergyNote: SettingsWords.saveEnergyNote
    )
  }

  /// Keyboard: Start in Control; the control shortcut as keys, or while it records, what to type and why the last key
  /// typed did nothing; the switch for system shortcuts, with the keys that go and what they wait for while they are on
  /// and Accessibility here is off; and Zoom to Type, with a word to draw large.
  static func keyboardPage(
    _ preferences: PreferenceValues,
    recording: Bool,
    typed: ShortcutTyped?,
    accessibility: Bool,
    macOS: OperatingSystemVersion
  ) -> KeyboardPageState {
    var shortcut = ShortcutCardPresenter.card(
      preferences.controlShortcut,
      standard: .standard,
      recording: recording,
      typed: typed,
      here: .mac
    )
    if !recording {
      shortcut.change = SettingsWords.change
    }
    return KeyboardPageState(
      startInControl: SwitchRowState(
        title: SettingLabelWords.startInControl,
        detail: SettingLabelWords.startInControlDetail,
        isOn: preferences.startsInControl
      ),
      shortcutTitle: SettingsWords.shortcut,
      shortcut: shortcut,
      title: SettingsWords.whileYouControl,
      systemShortcuts: SwitchRowState(
        title: SettingsWords.systemShortcuts,
        detail: SettingsWords.systemShortcutsDetail,
        isOn: preferences.systemShortcuts
      ),
      systemShortcutKeys: SettingsWords.systemShortcutKeys,
      systemShortcutsProblem: preferences.systemShortcuts && !accessibility
        ? WarningRowState(
          text: SettingsWords.shortcutsOff(Permission.accessibility.title(on: macOS)),
          action: RowAction(title: SettingsWords.allow, event: .allow(Permission.accessibility.rawValue))
        ) : nil,
      zoomToType: SwitchRowState(
        title: SettingLabelWords.zoomToType,
        detail: SettingsWords.zoomToTypeDetail,
        isOn: preferences.zoomsToType
      ),
      zoomSample: SettingsWords.zoomSample
    )
  }
}
