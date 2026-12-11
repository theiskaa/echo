import EchoUI

/// What the window adds after a visit's controls in the bar's View menu. Show Keys or Hide Keys and Customize Keys are
/// always there, for the menu the controls fold into one column wide. On a device with no menu bar the bar also holds
/// what the menu bar would: Show Keyboard or Hide Keyboard and the Mac's own items, with a View menu of their own two
/// columns wide. Pure.
nonisolated enum WindowItems {
  /// The items.
  ///
  /// - Parameters:
  ///   - keys: Show Keys or Hide Keys.
  ///   - keyboard: Show Keyboard or Hide Keyboard, while either applies
  ///     (``keyboard(controls:rowShows:hardwareKeyboard:up:)``).
  ///   - keyboardUp: Whether Echo's keyboard is up.
  ///   - mac: The Mac's own menu, as the menu bar would show it, while a visit is under way.
  ///   - menuBar: Whether the device has a menu bar, which then holds the keyboard's item and the Mac's.
  /// - Returns: What the bar's View menu holds after the controls.
  static func state(
    keys: String,
    keyboard: String?,
    keyboardUp: Bool,
    mac: MobileMacMenu?,
    menuBar: Bool
  ) -> WindowItemsState {
    guard !menuBar else {
      return WindowItemsState(keys: keys, customize: KeyRowEditorWords.menuItem)
    }
    return WindowItemsState(
      keys: keys,
      customize: KeyRowEditorWords.menuItem,
      keyboard: keyboard,
      keyboardUp: keyboardUp,
      mac: mac.map {
        MacItemsState(
          name: $0.name,
          switchApps: $0.switchApps,
          spotlight: $0.spotlight,
          quitApp: $0.quitApp,
          sends: $0.sends
        )
      },
      ownMenu: true
    )
  }

  /// Show Keyboard, or Hide Keyboard while Echo's keyboard is up: a menu brings it up or puts it away only where
  /// nothing else on the stage does, while the person controls the Mac with no keys row, whose Keyboard key would, and
  /// no hardware keyboard.
  ///
  /// - Parameters:
  ///   - controls: Whether the person controls the Mac, or will once a paused picture comes back.
  ///   - rowShows: Whether the person's Show Keys shows the keys row now.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached.
  ///   - up: Whether Echo's keyboard is up.
  /// - Returns: The item's title; nil while it doesn't apply.
  static func keyboard(controls: Bool, rowShows: Bool, hardwareKeyboard: Bool, up: Bool) -> String? {
    guard controls, !rowShows, !hardwareKeyboard else {
      return nil
    }
    return up ? KeyRowWords.hideKeyboard : KeyRowWords.showKeyboard
  }
}
