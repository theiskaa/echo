import EchoWire

/// What iPadOS does to a press before Echo sees it, undone, and which presses stay the iPad's.
nonisolated enum PressRules {
  // The period key's usage: iPadOS gives ⌘. on it as a bare Escape, with no modifier.
  private static let period = 0x37

  /// The modifiers a key goes to the Mac with: its own, but for ⌘., which iPadOS turns into a bare Escape on the
  /// period key. That goes with the modifier keys held, ⌘ among them, so the Mac gets the ⌘. the person pressed, which
  /// cancels a dialog or stops a command in Terminal, rather than a period. The Esc key itself is never touched.
  ///
  /// - Parameters:
  ///   - usage: The press's HID usage.
  ///   - isEscape: Whether its characters, ignoring modifiers, are UIKit's Escape, `UIKeyCommand.inputEscape`.
  ///   - flags: The modifiers UIKit gave it.
  ///   - held: The modifiers of the modifier keys held, as their own presses showed them.
  /// - Returns: The modifiers it goes with.
  static func modifiers(usage: Int, isEscape: Bool, flags: Modifiers, held: Modifiers) -> Modifiers {
    usage == period && isEscape ? flags.union(held) : flags
  }

  /// Whether a press goes on to the system rather than to the Mac. While only watching, every one does, so Echo's own
  /// menu keys work. While controlling, only ⌘V does, so UIKit makes it the paste in which Echo reads what was copied
  /// here without asking; ⌥⇧⌘V and the like go to the Mac as keys. ⌘V is told by its characters, whatever Caps Lock
  /// is, as UIKit tells its own paste.
  ///
  /// - Parameters:
  ///   - characters: The press's characters, ignoring modifiers.
  ///   - modifiers: The modifiers it goes with.
  ///   - controlling: Whether the person is controlling the Mac.
  /// - Returns: Whether the system gets it.
  static func passesOn(characters: String, modifiers: Modifiers, controlling: Bool) -> Bool {
    guard controlling else {
      return true
    }
    return modifiers.subtracting(.capsLock) == .command && characters.lowercased() == "v"
  }
}
