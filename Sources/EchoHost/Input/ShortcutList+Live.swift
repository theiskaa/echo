extension ShortcutList {
  /// The list as System Settings' Keyboard Shortcuts shows it, read on the main actor each time.
  static let live = ShortcutList { await SymbolicHotKeys.read() }
}
