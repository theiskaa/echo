import EchoFront
import EchoUI
import Foundation

/// Keyboard in Settings on iOS, one page for every device: the control shortcut first, as on the Mac; the way to
/// Customize Keys, and Customize Keys itself with the form for a shortcut of the person's own while one is open; Show
/// Keys, Always, Automatically or Never, and the switch for the keys' haptics where the device plays them; Zoom to
/// Type, on unless the person turned it off, and Line Typing, off until they turn it on; and the hardware keyboard's
/// switches, ⌥Tab and ⌥Space and ⌘. as Esc, and Trackpad Swipes, the key that makes a trackpad's two-finger swipe the
/// Mac's. Each row has its symbol, as the Mac's rows do. Held keys repeat at the Mac's own pace, so there is no choice
/// of it here. Its words name the device's own system. With Never, where the device has no menu bar, it says where the
/// keyboard comes from, as the keys row's Keyboard key no longer shows.
extension MobileSettingsPresenter {
  /// Settings' Keyboard.
  ///
  /// - Parameters:
  ///   - keys: The person's choices, and whether the device plays haptics.
  ///   - shortcut: The control shortcut's card.
  ///   - here: The device, whose system the footnotes name and whose row Customize Keys shows.
  ///   - menuBar: Whether the device has a menu bar.
  /// - Returns: What it draws.
  static func keyboard(
    _ keys: MobileKeysChoice,
    shortcut: ShortcutCardState,
    here: Here,
    menuBar: Bool
  ) -> MobileKeyboardSettingsState {
    MobileKeyboardSettingsState(
      keys: MobileSettingsWords.keys,
      customize: KeyRowEditorWords.title,
      editor: KeyRowEditorPresenter.state(keys.keyRow, width: keys.rowWidth, here: here),
      shortcutForm: keys.shortcut.map { ShortcutEditorPresenter.state($0, choice: keys.keyRow, mac: keys.mac) },
      showKeys: MenuRowState(
        title: MobileSettingsWords.showKeys,
        choices: showKeysChoices.map(showKeysWord),
        chosen: showKeysChoices.firstIndex(of: keys.showKeys) ?? .zero,
        symbol: SettingsRowSymbols.showKeys
      ),
      haptics: keys.playsHaptics ? haptics(keys.haptics) : nil,
      keysFootnote: keysFootnote(never: keys.showKeys == .never, menuBar: menuBar),
      zoomToType: SwitchRowState(
        title: SettingLabelWords.zoomToType,
        detail: MobileSettingsWords.zoomToTypeDetail,
        isOn: keys.zoomsToType,
        symbol: SettingsRowSymbols.zoomToType
      ),
      lineTyping: SwitchRowState(
        title: MobileSettingsWords.lineTyping,
        detail: MobileSettingsWords.lineTypingDetail,
        isOn: keys.lineTyping,
        symbol: SettingsRowSymbols.lineTyping
      ),
      hardwareKeyboard: MobileSettingsWords.hardwareKeyboard,
      shortcut: shortcut,
      remaps: SwitchRowState(
        title: MobileSettingsWords.remaps,
        detail: nil,
        isOn: keys.keyboard.remaps,
        symbol: SettingsRowSymbols.remaps
      ),
      periodEscapes: SwitchRowState(
        title: MobileSettingsWords.periodEscapes,
        detail: nil,
        isOn: keys.keyboard.periodEscapes,
        symbol: SettingsRowSymbols.periodEscapes
      ),
      swipeKey: MenuRowState(
        title: MobileSettingsWords.swipeKey,
        choices: SwipeKey.allCases.map(swipeKeyWord),
        chosen: SwipeKey.allCases.firstIndex(of: keys.keyboard.swipeKey) ?? .zero,
        symbol: SettingsRowSymbols.swipeKey
      ),
      hardwareFootnote: hardwareFootnote(here, swipeKey: keys.keyboard.swipeKey)
    )
  }

  /// Trackpad Swipes' choice at `place`.
  ///
  /// - Parameter place: The choice's place in the menu.
  /// - Returns: The choice; ⌃ for a place the menu doesn't have.
  static func swipeKey(_ place: Int) -> SwipeKey {
    SwipeKey.allCases.indices.contains(place) ? SwipeKey.allCases[place] : .control
  }

  // A Trackpad Swipes choice's words.
  private static func swipeKeyWord(_ key: SwipeKey) -> String {
    key.symbol.map(MobileSettingsWords.swipeWith) ?? MobileSettingsWords.swipeOff
  }

  // Under the hardware keyboard's switches: what iPadOS keeps, ⌘. as Esc, and what the key chosen for Trackpad Swipes
  // does, with one chosen.
  private static func hardwareFootnote(_ here: Here, swipeKey: SwipeKey) -> String {
    let swipes = swipeKey.symbol.map(MobileSettingsWords.swipeLine)
    return [MobileSettingsWords.hardwareFootnote(here), swipes]
      .compactMap(\.self)
      .joined(separator: " ")
  }

  // Under Show Keys' choices: what Automatically shows and how a modifier is held, and with Never, where no menu bar
  // holds Show Keyboard and no key on the row brings the keyboard up, where it comes from instead.
  private static func keysFootnote(never: Bool, menuBar: Bool) -> String {
    guard never, !menuBar else {
      return MobileSettingsWords.keysFootnote
    }
    return [MobileSettingsWords.keysFootnote, MobileSettingsWords.keyboardFromView].joined(separator: " ")
  }

  // Show Keys' choices, in their order.
  private static let showKeysChoices: [ShowKeys] = [.always, .automatically, .never]

  /// Show Keys' choice at `place`.
  ///
  /// - Parameter place: The choice's place in the menu.
  /// - Returns: The choice; Automatically for a place the menu doesn't have.
  static func showKeys(_ place: Int) -> ShowKeys {
    showKeysChoices.indices.contains(place) ? showKeysChoices[place] : .automatically
  }

  // A Show Keys choice's word.
  private static func showKeysWord(_ choice: ShowKeys) -> String {
    switch choice {
    case .always: MobileSettingsWords.always
    case .automatically: MobileSettingsWords.automatically
    case .never: MobileSettingsWords.never
    }
  }

  // The switch for the keys' haptics.
  private static func haptics(_ isOn: Bool) -> SwitchRowState {
    SwitchRowState(
      title: MobileSettingsWords.haptics,
      detail: MobileSettingsWords.hapticsDetail,
      isOn: isOn,
      symbol: SettingsRowSymbols.haptics
    )
  }
}
