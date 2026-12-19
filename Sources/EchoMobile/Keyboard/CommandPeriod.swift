import EchoWire

/// ⌘. as iPadOS gives it, undone: a bare Escape on the period key, with no modifier.
nonisolated enum CommandPeriod {
  // The period key's usage.
  private static let period = 0x37

  /// Whether a press is ⌘., which iPadOS gives as a bare Escape on the period key: with ⌘. as Esc on, it goes to the
  /// Mac as the Esc key, as iPadOS itself takes it, so a keyboard with no Esc key can still send one; off, it goes as
  /// the ⌘. the person pressed (``modifiers(usage:isEscape:flags:held:)``, ``character(_:usage:)``).
  ///
  /// - Parameters:
  ///   - usage: The press's HID usage.
  ///   - isEscape: Whether its characters, ignoring modifiers, are UIKit's Escape.
  /// - Returns: Whether it is ⌘..
  static func isCommandPeriod(usage: Int, isEscape: Bool) -> Bool {
    usage == period && isEscape
  }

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

  /// The character a key types, as the Mac has it: UIKit's names for keys that type nothing read as the Mac's
  /// characters (``MobileKeyCharacters``), and the period key that iPadOS made an Escape with ⌘ types its period.
  ///
  /// - Parameters:
  ///   - characters: The press's characters, ignoring modifiers, as UIKit gives them.
  ///   - usage: The press's HID usage.
  /// - Returns: The Mac's character for it.
  static func character(_ characters: String, usage: Int) -> String {
    usage == period && characters == MobileKeyCharacters.escape ? "." : MobileKeyCharacters.mac(characters)
  }
}
