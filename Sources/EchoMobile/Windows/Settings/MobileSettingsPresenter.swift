import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings on iOS, which are about Echo on this device, as each Mac has its page on the home: this device's name at
/// the top of the first page, changed where it stands; a row for Keyboard (``keyboard(_:shortcut:menuBar:)``), with
/// the control shortcut drawn as the Mac's Settings draws it, and for Touch (``touch(_:)``), how fingers point on a
/// Mac with no pick, and the gestures; Files, where files sent or pasted go on every Mac (``sentFilesMenu(_:)``);
/// Save Energy's switch with what it does under it; and the app's name, version and a line on it at the foot. The
/// pages open over the first stay as the person left them. Esc closes Settings unless the control shortcut is being
/// recorded or a name changed, which Esc ends instead. Pure.
enum MobileSettingsPresenter {
  /// The sections the first page has a row for, in order.
  static let sections: [SettingsSection] = [.keyboard, .touch]

  /// Settings.
  ///
  /// - Parameters:
  ///   - ownName: What the Macs call this device until the person names it.
  ///   - look: The name chosen for this device, if one is.
  ///   - editing: This device's name, or a Mac's name and icon, while they are changed, if they are.
  ///   - keys: The keyboard's choices, and the shortcut's recording.
  ///   - pointing: How fingers point on a Mac with no pick of its own, as the person chose; nil for Automatically.
  ///   - tracking: How fast Trackpad mode's pointer goes, as the person set it.
  ///   - leftHanded: Whether the pad's corner stands on its left.
  ///   - dragLock: Whether a drag on the pad holds after its lift until a tap.
  ///   - saveEnergy: Whether Echo saves in Low Power Mode and Low Data Mode.
  ///   - sentFiles: Where files sent or pasted go on every Mac, as the person chose.
  ///   - path: The pages open over the first.
  ///   - version: The app's version and build.
  ///   - here: The device, which Settings' words name, and whose system a refused shortcut names.
  ///   - menuBar: Whether the device has a menu bar; with none, Never says the keyboard comes from the visit's ⋯ menu.
  /// - Returns: What Settings draws.
  static func state(
    ownName: String,
    look: MacLook,
    editing: MacEdit?,
    keys: MobileKeysChoice,
    pointing: TouchMode?,
    tracking: TrackingSpeed = .standard,
    leftHanded: Bool = false,
    dragLock: Bool = false,
    saveEnergy: Bool,
    sentFiles: SentFiles = .place,
    path: [MobileSettingsPage],
    version: (number: String, build: String),
    here: Here,
    menuBar: Bool
  ) -> MobileSettingsState {
    let shortcut = ShortcutCardPresenter.card(
      keys.keyboard.shortcut,
      standard: .standard,
      recording: keys.recording,
      typed: keys.typed,
      here: here
    )
    let keyboard = keyboard(keys, shortcut: shortcut, menuBar: menuBar)
    return MobileSettingsState(
      title: MobileSettingsWords.title,
      close: MobileSettingsWords.close,
      closesOnEscape: !keys.recording && editing == nil && keyboard.shortcutForm?.isChanged != true,
      path: path,
      sections: sections.map { row($0, pointing: pointing) },
      device: device(look, ownName: ownName, editing: editing, here: here),
      files: sentFilesMenu(sentFiles),
      filesFootnote: MobileSettingsWords.sentFilesFootnote,
      saveEnergy: SwitchRowState(
        title: SettingLabelWords.saveEnergy,
        detail: nil,
        isOn: saveEnergy,
        symbol: SettingsRowSymbols.saveEnergy,
        tint: .green
      ),
      saveEnergyNote: MobileSettingsWords.saveEnergyNote,
      keyboard: keyboard,
      touch: touch(pointing, tracking: tracking, leftHanded: leftHanded, dragLock: dragLock, here: here),
      gestures: GestureListPresenter.state(
        keys.keyboard,
        inUse: pointing ?? .trackpad,
        dragLock: dragLock,
        here: here
      ),
      aboutTitle: MobileSettingsWords.aboutTitle(version.number, version.build),
      aboutNote: MobileSettingsWords.aboutNote
    )
  }

  // A section's row on the first page, with where the section stands: how fingers point on a Mac with no pick.
  // Keyboard holds too much for one word.
  private static func row(_ section: SettingsSection, pointing: TouchMode?) -> SettingsSectionRow {
    switch section {
    case .touch:
      SettingsSectionRow(section: section, title: section.title, value: pointingWord(pointing))
    case .keyboard, .macs, .picture, .about, .sharing:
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
