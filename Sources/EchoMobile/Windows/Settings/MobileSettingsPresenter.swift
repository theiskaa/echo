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
  ///   - session: What Settings keeps of its own: the pages open over the first, this device's name or a Mac's name
  ///     and icon while they are changed, and why the last Forget failed.
  ///   - facts: Everything else it draws from.
  /// - Returns: What Settings draws.
  static func state(session: MobileSettingsSession, facts: MobileSettingsFacts) -> MobileSettingsState {
    let (keys, here, editing) = (facts.keys, facts.here, session.editing)
    let macs = facts.paired.map { remembered($0, looks: facts.looks, here: here) }
    let pointingMenus = macs.map { mac in
      (mac.id, pointingMenu(picked: facts.picks[mac.id], symbol: SettingsRowSymbols.pointing))
    }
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
      path: shown(session.path, paired: macs),
      sections: groups.map { group in group.map { row($0, facts) } },
      device: DeviceSummary(
        name: facts.looks.thisDevice.shownName(own: facts.ownName),
        symbol: (here.ownIcon ?? facts.looks.thisDevice.shownIcon(own: facts.ownName)).symbol,
        status: MobileSettingsWords.thisDevice(here),
        isLive: nil,
        edit: MacEditorWords.edit
      ),
      deviceEditor: deviceEditor(editing, here: here),
      macs: MobileMacsSettingsState(
        list: MacListState(
          title: MobileSettingsWords.pairedMacs,
          macs: macs,
          empty: MobileSettingsWords.none,
          footnote: session.forgetFailed
        ),
        add: MacWords.addMac,
        edit: MacEditorWords.edit,
        editor: editor(editing, paired: macs, here: here),
        address: MacWords.address,
        pointing: Dictionary(uniqueKeysWithValues: pointingMenus),
        pointingFootnote: MobileSettingsWords.macPointingFootnote,
        forgetMac: MobileSettingsWords.forgetMac,
        forget: MacWords.forget,
        sentFiles: sentFilesMenu(facts.sentFiles),
        sentFilesFootnote: MobileSettingsWords.sentFilesFootnote
      ),
      picture: picture(saveEnergy: facts.saveEnergy, sleepsSooner: facts.sleepsSooner, here: here),
      keyboard: keyboard(keys, shortcut: shortcut, here: here, menuBar: facts.menuBar),
      touch: touch(
        facts.pointing,
        tracking: facts.tracking,
        leftHanded: facts.leftHanded,
        dragLock: facts.dragLock,
        here: here
      ),
      gestures: GestureListPresenter.state(keys.keyboard),
      about: AboutPageState(
        name: MobileSettingsWords.appName,
        version: AboutWords.version(facts.version, facts.build),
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
  private static func row(_ section: SettingsSection, _ facts: MobileSettingsFacts) -> SettingsSectionRow {
    switch section {
    case .macs:
      SettingsSectionRow(
        section: section,
        title: section.title,
        badge: facts.paired.isEmpty ? nil : facts.paired.count.formatted()
      )
    case .keyboard:
      SettingsSectionRow(section: section, title: section.title, value: facts.keys.keyboard.shortcut.capped)
    case .touch:
      SettingsSectionRow(section: section, title: section.title, value: pointingWord(facts.pointing))
    case .about:
      SettingsSectionRow(section: section, title: section.title, value: facts.version)
    case .picture:
      SettingsSectionRow(section: section, title: section.title, value: saveEnergyWord(facts.saveEnergy))
    case .sharing:
      SettingsSectionRow(section: section, title: section.title)
    }
  }

  // The editor of this device's name by its card, while it is changed there.
  private static func deviceEditor(_ edit: MacEdit?, here: Here) -> MacEditorState? {
    guard let edit, edit.mac == .thisDevice else {
      return nil
    }
    return MacEditorPresenter.state(edit, target: .thisMac, here: here)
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
