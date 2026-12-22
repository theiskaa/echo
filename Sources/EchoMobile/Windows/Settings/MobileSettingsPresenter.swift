import EchoFront
import EchoLink
import EchoUI
import Foundation

/// Settings on iOS, organised as iOS's own: this device's card at the top of the first page, the Mac's own, with Edit…
/// and the editor of its name while that is open; the first page's rows in their groups, each with where its section
/// stands; Macs, the paired Macs, each with a page of its own, where the Mac's
/// editor changes its name and icon, with how fingers point on it and Forget, and where files sent or pasted go on
/// every Mac (``sentFilesMenu(_:)``); Picture
/// (``picture(saveEnergy:sleepsSooner:here:)``), with Save Energy; Keyboard
/// (``keyboard(_:shortcut:here:menuBar:)``), with the control shortcut drawn as the Mac's Settings draws it;
/// Touch (``touch(_:)``), how fingers point on a Mac with no pick, and the gestures; and About, as the Mac's.
/// The pages open over the first stay as the person left them, but for a Mac's page once its Mac is no longer paired,
/// which goes with any page over it. Esc closes Settings unless the control shortcut is being recorded or a Mac's name
/// changed, which Esc ends instead. Pure.
enum MobileSettingsPresenter {
  /// The first page's sections, in their groups, in order.
  static let groups: [[SettingsSection]] = [[.macs], [.picture, .keyboard, .touch], [.about]]

  /// Settings.
  ///
  /// - Parameters:
  ///   - ownName: What the Macs call this device until the person names it.
  ///   - paired: The Macs this device is paired with.
  ///   - looks: The names and icons shown, this device's and a Mac's being changed among them as the editor has them.
  ///   - editing: This device's name, or a Mac's name and icon, while they are changed in Settings, if they are.
  ///   - forgetFailed: Why the last Forget failed, if it did.
  ///   - keys: The keyboard's choices, and the shortcut's recording.
  ///   - pointing: How fingers point on a Mac with no pick of its own, as the person chose; nil for Automatically.
  ///   - tracking: How fast Trackpad mode's pointer goes, as the person set it.
  ///   - leftHanded: Whether the pad's corner stands on its left.
  ///   - dragLock: Whether a drag on the pad holds after its lift until a tap.
  ///   - picks: How fingers point on each Mac the person picked a way for, by the Mac's ``ListedMac/choiceID``.
  ///   - saveEnergy: Whether Echo saves in Low Power Mode and Low Data Mode.
  ///   - sentFiles: Where files sent or pasted go on every Mac, as the person chose.
  ///   - sleepsSooner: Whether the device's screen sleeps sooner in Low Power Mode.
  ///   - path: The pages open over the first.
  ///   - version: The app's version and build.
  ///   - here: The device, which Settings' words name, and whose system a refused shortcut names.
  ///   - menuBar: Whether the device has a menu bar; with none, Never says the keyboard comes from View in the bar.
  /// - Returns: What Settings draws.
  static func state(
    ownName: String,
    paired: [PairedMac],
    looks: MacLooks,
    editing: MacEdit?,
    forgetFailed: String?,
    keys: MobileKeysChoice,
    pointing: TouchMode?,
    tracking: TrackingSpeed = .standard,
    leftHanded: Bool = false,
    dragLock: Bool = false,
    picks: [String: TouchMode],
    saveEnergy: Bool,
    sentFiles: SentFiles = .place,
    sleepsSooner: Bool,
    path: [MobileSettingsPage],
    version: (number: String, build: String),
    here: Here,
    menuBar: Bool
  ) -> MobileSettingsState {
    let macs = paired.map { remembered($0, looks: looks, here: here) }
    let pointingMenus = macs.map { ($0.id, pointingMenu(picked: picks[$0.id], symbol: SettingsRowSymbols.pointing)) }
    let shortcut = ShortcutCardPresenter.card(
      keys.keyboard.shortcut,
      standard: .standard,
      recording: keys.recording,
      typed: keys.typed,
      here: here
    )
    return MobileSettingsState(
      title: MobileSettingsWords.title,
      close: MobileSettingsWords.close,
      closesOnEscape: !keys.recording && editing == nil,
      path: shown(path, paired: macs),
      sections: groups.map { group in
        group.map { section in
          row(
            section,
            paired: macs.count,
            keys: keys.keyboard.shortcut,
            pointing: pointing,
            saveEnergy: saveEnergy,
            version: version.number
          )
        }
      },
      device: device(looks.thisDevice, ownName: ownName, editing: editing, here: here),
      macs: MobileMacsSettingsState(
        list: MacListState(
          title: MobileSettingsWords.pairedMacs,
          macs: macs,
          empty: MobileSettingsWords.none,
          footnote: forgetFailed
        ),
        add: MacWords.addMac,
        edit: MacEditorWords.edit,
        editor: editor(editing, paired: macs, here: here),
        address: MacWords.address,
        pointing: Dictionary(uniqueKeysWithValues: pointingMenus),
        pointingFootnote: MobileSettingsWords.macPointingFootnote,
        forgetMac: MobileSettingsWords.forgetMac,
        forget: MacWords.forget,
        sentFiles: sentFilesMenu(sentFiles),
        sentFilesFootnote: MobileSettingsWords.sentFilesFootnote
      ),
      picture: picture(saveEnergy: saveEnergy, sleepsSooner: sleepsSooner, here: here),
      keyboard: keyboard(keys, shortcut: shortcut, menuBar: menuBar),
      touch: touch(pointing, tracking: tracking, leftHanded: leftHanded, dragLock: dragLock, here: here),
      gestures: GestureListPresenter.state(keys.keyboard, inUse: pointing ?? .trackpad, here: here),
      about: AboutPageState(
        name: MobileSettingsWords.appName,
        version: AboutWords.version(version.number, version.build),
        note: AboutWords.note,
        checksForUpdates: nil
      )
    )
  }

  /// A paired Mac as Settings lists it and as Forget asks about it, in Settings and from its row in the sidebar: by
  /// the name and icon shown, with its address.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - looks: The names and icons shown.
  ///   - here: The device, which Forget's question asks to be forgotten on the Mac too.
  /// - Returns: The Mac, with Forget's question and what Forget sends.
  static func remembered(_ mac: PairedMac, looks: MacLooks, here: Here) -> RememberedMac {
    RememberedMacPresenter.opened(
      mac,
      id: mac.choiceID,
      forgets: mac.choiceID,
      detail: mac.address ?? "",
      looks: looks
    ) { shown in
      (MacWords.forgetQuestion(shown.inSentence), MobileSettingsWords.forgetDetail(shown.inSentence, here: here))
    }
  }

  // A section's row on the first page, with where the section stands: how many Macs are paired, whether Echo saves
  // energy, the control shortcut's keys, how fingers point on a Mac with no pick, or the app's version.
  private static func row(
    _ section: SettingsSection,
    paired: Int,
    keys shortcut: ControlShortcut,
    pointing: TouchMode?,
    saveEnergy: Bool,
    version: String
  ) -> SettingsSectionRow {
    switch section {
    case .macs:
      SettingsSectionRow(section: section, title: section.title, badge: paired > .zero ? paired.formatted() : nil)
    case .keyboard:
      SettingsSectionRow(section: section, title: section.title, value: shortcut.capped)
    case .touch:
      SettingsSectionRow(section: section, title: section.title, value: pointingWord(pointing))
    case .about:
      SettingsSectionRow(section: section, title: section.title, value: version)
    case .picture:
      SettingsSectionRow(section: section, title: section.title, value: saveEnergyWord(saveEnergy))
    case .sharing:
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

  // The editor of a paired Mac's name and icon on its page, while the Mac is changed there and is still paired.
  private static func editor(_ edit: MacEdit?, paired: [RememberedMac], here: Here) -> MacEditorState? {
    guard let edit, case .other(let id) = edit.mac, paired.contains(where: { $0.id == id }) else {
      return nil
    }
    return MacEditorPresenter.state(edit, target: .mac(id), here: here)
  }

  // The pages open over the first, up to the page of a Mac no longer paired, which goes with any page over it.
  private static func shown(_ path: [MobileSettingsPage], paired: [RememberedMac]) -> [MobileSettingsPage] {
    let gone = path.firstIndex { page in
      guard case .mac(let id) = page else {
        return false
      }
      return !paired.contains { $0.id == id }
    }
    return gone.map { Array(path[..<$0]) } ?? path
  }
}
