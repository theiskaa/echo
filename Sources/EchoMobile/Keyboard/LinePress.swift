import EchoFront

/// Which hardware keys stay with the line in Line rather than going to the Mac: every key that types or edits, alone or
/// with Shift or Option; ⌘V, which pastes into the line; and ⌘A, ⌘C, ⌘X, ⌘Z, and ⌘ with Delete, Forward Delete, an
/// arrow, Home, End, Page Up or Page Down, so a hand used to editing never changes the Mac's document while writing the
/// line. A modifier key alone, and any other shortcut with ⌘ or ⌃, still go to the Mac. Pure.
nonisolated enum LinePress {
  // The HID usages of A, C, V, X and Z, Delete, Forward Delete, the arrows, Home, End, Page Up and Page Down, which
  // with ⌘ stay with the line.
  private static let editing: Set<Int> = [
    0x04, 0x06, 0x19, 0x1B, 0x1D, 0x2A, 0x4C, 0x4F, 0x50, 0x51, 0x52, 0x4A, 0x4D, 0x4B, 0x4E,
  ]
  // UIKit's flags for ⌃ and ⌘.
  private static let control = 0x40000
  private static let command = 0x100000
  // The HID usages of Return and the keypad's Enter.
  private static let returns: Set<Int> = [0x28, 0x58]

  /// Whether `press` writes or edits the line. The control shortcut never does, so it takes or gives back control
  /// whatever it is.
  ///
  /// - Parameters:
  ///   - press: The key press.
  ///   - shortcut: The control shortcut.
  /// - Returns: Whether it does.
  static func edits(_ press: KeyPress, shortcut: ControlShortcut) -> Bool {
    guard let code = HIDKeyCodes.code(press.usage), !KeyCode.isModifier(code),
      !shortcut.matches(code, ModifierKeys.modifiers(press.flags))
    else {
      return false
    }
    guard press.flags & control == 0 else {
      return false
    }
    return press.flags & command == 0 || editing.contains(press.usage)
  }

  /// Whether `press` is ⌘Return, which inserts a waiting line and a Return after it, as the strip's Insert and Return
  /// does. The control shortcut never is.
  ///
  /// - Parameters:
  ///   - press: The key press.
  ///   - shortcut: The control shortcut.
  /// - Returns: Whether it is.
  static func insertsAndReturns(_ press: KeyPress, shortcut: ControlShortcut) -> Bool {
    let modifiers = ModifierKeys.modifiers(press.flags)
    guard returns.contains(press.usage), modifiers.intersection(.chord) == .command,
      let code = HIDKeyCodes.code(press.usage)
    else {
      return false
    }
    return !shortcut.matches(code, modifiers)
  }
}
