import EchoWire

extension KeyRepeat {
  // The keys that move and select, which repeat with ⌘ or ⌃ too on a Mac's keyboard: the arrows, Home, End, Page Up
  // and Page Down.
  private static let moving = KeyCode.arrows.union([KeyCode.home, KeyCode.end, KeyCode.pageUp, KeyCode.pageDown])

  /// Whether a key held repeats on the shared Mac, by where it comes from. Typing, deleting and moving repeat, a
  /// command doesn't, and each keyboard draws that line its own way:
  ///
  /// - A Mac's keyboard: a key with ⌘ or ⌃ is a command, as ⌘W, ⌘Q, ⌘Delete or ⌃D, which held would close, quit,
  ///   delete or end one thing after another; only the keys that move and select repeat with them.
  /// - A hardware keyboard on this device: only a key with ⌘ is a command, so ⌘W and ⌘→ go once, and ⌃D repeats.
  /// - The keys row: only the keys that move through text repeat (``KeyRowCodes/repeating``), the arrows, ⌫, ⌦, Page Up
  ///   and Page Down, and none with ⌘, as ⌘⌫ must never delete line after line. Esc, Tab, the F-keys, Home and End go
  ///   once, however long a finger holds them, Echo's choice for keys under a finger.
  ///
  /// - Parameters:
  ///   - key: The key going down, with the modifiers it went with.
  ///   - source: Where it comes from.
  /// - Returns: Whether it repeats while held.
  package static func repeats(_ key: Key, from source: KeyRepeatSource) -> Bool {
    switch source {
    case .macKeyboard:
      key.modifiers.isDisjoint(with: [.command, .control]) || moving.contains(key.code)
    case .deviceKeyboard:
      !key.modifiers.contains(.command)
    case .keyRow:
      KeyRowCodes.repeating.contains(key.code) && !key.modifiers.contains(.command)
    }
  }
}
