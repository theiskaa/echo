import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings on iOS, which are about Echo on this device, as each Mac has its page on the home: this device's name at
/// the top of the first page, changed where it stands; a row for Keyboard (``keyboard(_:shortcut:menuBar:)``), with
/// the control shortcut drawn as the Mac's Settings draws it, and for Touch
/// (``touch(_:tracking:leftHanded:dragLock:macs:here:)``), how fingers point on a Mac with no pick, and the gestures,
/// and for Full Screen (``fullScreen(_:)``), what the sides bring there;
/// Files, where files sent or pasted go on every Mac (``sentFilesMenu(_:)``); the switch for Echo's haptics, where the
/// device plays them; Save Energy's switch with what it does under it; Start in Control's, the same; and the app's
/// name, version and a line on it at the foot. The pages open over the first stay as the person left them. Esc closes
/// Settings unless the control shortcut is being recorded or a name changed, which Esc ends instead. Pure.
enum MobileSettingsPresenter {
  /// The sections the first page has a row for, in order.
  static let sections: [SettingsSection] = [.keyboard, .touch, .fullScreen]

  /// Settings.
  ///
  /// - Parameters:
  ///   - session: What Settings keeps of its own: the pages open over the first, and this device's name, or a Mac's
  ///     name and icon, while they are changed.
  ///   - facts: Everything else it draws from.
  /// - Returns: What Settings draws.
  static func state(session: MobileSettingsSession, facts: MobileSettingsFacts) -> MobileSettingsState {
    let (keys, here, editing) = (facts.keys, facts.here, session.editing)
    let shortcut = ShortcutCardPresenter.card(
      keys.keyboard.shortcut,
      standard: .standard,
      recording: keys.recording,
      typed: keys.typed,
      here: here
    )
    let keyboard = keyboard(keys, shortcut: shortcut, menuBar: facts.menuBar)
    return MobileSettingsState(
      title: MobileSettingsWords.title,
      close: MobileSettingsWords.close,
      closesOnEscape: !keys.recording && editing == nil && keyboard.shortcutForm?.isChanged != true,
      path: session.path,
      sections: sections.map { row($0, pointing: facts.pointing) },
      device: device(facts.look, ownName: facts.ownName, editing: editing, here: here),
      files: sentFilesMenu(facts.sentFiles),
      filesFootnote: MobileSettingsWords.sentFilesFootnote,
      haptics: keys.playsHaptics ? haptics(keys.haptics) : nil,
      saveEnergy: SwitchRowState(
        title: SettingLabelWords.saveEnergy,
        detail: nil,
        isOn: facts.saveEnergy,
        symbol: SettingsRowSymbols.saveEnergy,
        tint: .green
      ),
      saveEnergyNote: MobileSettingsWords.saveEnergyNote,
      startInControl: SwitchRowState(
        title: SettingLabelWords.startInControl,
        detail: nil,
        isOn: facts.startsInControl,
        symbol: SettingsRowSymbols.control,
        tint: .blue
      ),
      startInControlNote: SettingLabelWords.startInControlDetail,
      keyboard: keyboard,
      touch: touch(
        facts.pointing,
        tracking: facts.tracking,
        leftHanded: facts.leftHanded,
        dragLock: facts.dragLock,
        macs: facts.macs,
        here: here
      ),
      fullScreen: fullScreen(facts.fullScreen, keys: keys.keyRow),
      gestures: GestureListPresenter.state(
        keys.keyboard,
        inUse: facts.pointing ?? .trackpad,
        dragLock: facts.dragLock,
        fullScreen: facts.fullScreen,
        here: here
      ),
      aboutTitle: MobileSettingsWords.aboutTitle(facts.version),
      aboutNote: MobileSettingsWords.aboutNote
    )
  }

  // The switch for Echo's haptics.
  private static func haptics(_ isOn: Bool) -> SwitchRowState {
    SwitchRowState(
      title: MobileSettingsWords.haptics,
      detail: MobileSettingsWords.hapticsDetail,
      isOn: isOn,
      symbol: SettingsRowSymbols.haptics,
      tint: .pink
    )
  }

  // A section's row on the first page, with where the section stands: how fingers point on a Mac with no pick.
  // Keyboard holds too much for one word.
  private static func row(_ section: SettingsSection, pointing: TouchMode?) -> SettingsSectionRow {
    switch section {
    case .touch:
      SettingsSectionRow(section: section, title: section.title, value: pointingWord(pointing))
    case .keyboard, .fullScreen, .macs, .picture, .thisMac, .general, .permissions:
      SettingsSectionRow(section: section, title: section.title)
    }
  }

  // This device's name at the top of the first page: as the Macs see it, or, while it is changed, as typed so far,
  // which may be nothing.
  private static func device(_ look: MacLook, ownName: String, editing: MacEdit?, here: Here) -> DeviceNameState {
    let typed = editing.flatMap { $0.mac == .thisDevice ? $0.name : nil }
    return DeviceNameState(
      symbol: (here.ownIcon ?? look.shownIcon(own: ownName)).symbol,
      name: typed ?? look.shownName(own: ownName),
      own: ownName,
      label: MacEditorWords.name,
      isEditing: typed != nil,
      clear: MobileSettingsWords.clearName,
      footnote: MobileSettingsWords.nameFootnote(ownName)
    )
  }
}
