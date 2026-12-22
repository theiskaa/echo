import EchoFront
import EchoUI
import Foundation

/// Keyboard in Settings on iOS, one page for every device: the keys row first, the way to Customize Keys, and
/// Customize Keys itself with the form for a shortcut of the person's own while one is open, Show Keys, Always, When I
/// touch or Never, and the switch for the keys' haptics where the device plays them; typing, Zoom to Type, on unless
/// the person turned it off, and Line Typing, off until they turn it on; and what an attached keyboard does, the
/// control shortcut, on a page of its own, the switches for ⌥Tab and ⌥Space and for ⌘. as Esc, and Trackpad Swipes, the
/// key that makes a trackpad's two-finger swipe the Mac's. Each switch says what it does in one line under its name.
/// Held keys repeat at the Mac's own pace, so there is no choice of it here. With Never, where the device has no menu
/// bar, it says where the keyboard comes from, as the keys row's Keyboard key no longer shows.
extension MobileSettingsPresenter {
  /// Settings' Keyboard.
  ///
  /// - Parameters:
  ///   - keys: The person's choices, and whether the device plays haptics.
  ///   - shortcut: The control shortcut's card.
  ///   - here: The device, whose row Customize Keys shows.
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
        chosen: showKeysChoices.firstIndex(of: keys.showKeys) ?? .zero
      ),
      haptics: keys.playsHaptics ? haptics(keys.haptics) : nil,
      keysFootnote: keysFootnote(never: keys.showKeys == .never, menuBar: menuBar),
      typing: MobileSettingsWords.typing,
      zoomToType: SwitchRowState(
        title: SettingLabelWords.zoomToType,
        detail: MobileSettingsWords.zoomToTypeDetail,
        isOn: keys.zoomsToType
      ),
      lineTyping: SwitchRowState(
        title: MobileSettingsWords.lineTyping,
        detail: MobileSettingsWords.lineTypingDetail,
        isOn: keys.lineTyping
      ),
      hardwareKeyboard: MobileSettingsWords.hardwareKeyboard,
      shortcut: shortcut,
      shortcutShown: keys.keyboard.shortcut.capped,
      shortcutPage: MobileSettingsWords.controlShortcut,
      remaps: SwitchRowState(
        title: MobileSettingsWords.remaps,
        detail: MobileSettingsWords.remapsDetail,
        isOn: keys.keyboard.remaps
      ),
      periodEscapes: SwitchRowState(
        title: MobileSettingsWords.periodEscapes,
        detail: MobileSettingsWords.periodEscapesDetail,
        isOn: keys.keyboard.periodEscapes
      ),
      swipeKey: MenuRowState(
        title: MobileSettingsWords.swipeKey,
        choices: SwipeKey.allCases.map(swipeKeyWord),
        chosen: SwipeKey.allCases.firstIndex(of: keys.keyboard.swipeKey) ?? .zero
      ),
      hardwareFootnote: keys.keyboard.swipeKey.symbol.map(MobileSettingsWords.swipeLine)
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

  // Under the keys row's choices: how a modifier on the row is held, while the row ever shows; with Never, where no
  // menu bar holds Show Keyboard and no key on the row brings the keyboard up, where it comes from instead.
  private static func keysFootnote(never: Bool, menuBar: Bool) -> String? {
    guard never else {
      return MobileSettingsWords.keysFootnote
    }
    return menuBar ? nil : MobileSettingsWords.keyboardFromView
  }

  // Show Keys' choices, in their order.
  private static let showKeysChoices: [ShowKeys] = [.always, .automatically, .never]

  /// Show Keys' choice at `place`.
  ///
  /// - Parameter place: The choice's place in the menu.
  /// - Returns: The choice; When I touch for a place the menu doesn't have.
  static func showKeys(_ place: Int) -> ShowKeys {
    showKeysChoices.indices.contains(place) ? showKeysChoices[place] : .automatically
  }

  // A Show Keys choice's word.
  private static func showKeysWord(_ choice: ShowKeys) -> String {
    switch choice {
    case .always: MobileSettingsWords.always
    case .automatically: MobileSettingsWords.whenITouch
    case .never: MobileSettingsWords.never
    }
  }

  // The switch for the keys' haptics.
  private static func haptics(_ isOn: Bool) -> SwitchRowState {
    SwitchRowState(
      title: MobileSettingsWords.haptics,
      detail: MobileSettingsWords.hapticsDetail,
      isOn: isOn
    )
  }
}
