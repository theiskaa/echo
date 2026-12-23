import EchoFront

/// The names UIKit gives keys that type nothing to read, as the Mac's characters for them, so a shortcut picked on
/// iOS is written as a Mac writes it: "UIKeyInputEscape" is Esc, "UIKeyInputUpArrow" is ↑.
nonisolated enum MobileKeyCharacters {
  /// `UIKeyCommand.inputEscape`.
  static let escape = "UIKeyInputEscape"
  // How each name starts.
  private static let start = "UIKeyInput"
  // The function keys' names, before their number: "UIKeyInputF1".
  private static let function = "UIKeyInputF"
  private static let mac: [String: String] = [
    escape: KeyCharacters.escape, "UIKeyInputUpArrow": "\u{F700}", "UIKeyInputDownArrow": "\u{F701}",
    "UIKeyInputLeftArrow": "\u{F702}", "UIKeyInputRightArrow": "\u{F703}", "UIKeyInputHome": "\u{F729}",
    "UIKeyInputEnd": "\u{F72B}", "UIKeyInputPageUp": "\u{F72C}", "UIKeyInputPageDown": "\u{F72D}",
    "UIKeyInputDelete": "\u{F728}",
  ]

  /// Whether a key's characters are such a name, and nothing it types.
  ///
  /// - Parameter characters: The key's characters, as UIKit gives them.
  /// - Returns: Whether they are.
  static func isName(_ characters: String) -> Bool {
    characters.hasPrefix(start)
  }

  /// A key's character as the Mac has it: a named key's, F1 to F12 as the Mac's function keys, and any other as it is.
  ///
  /// - Parameter characters: The key's characters with no modifier applied, as UIKit gives them.
  /// - Returns: The Mac's character for it.
  static func mac(_ characters: String) -> String {
    if let named = mac[characters] {
      return named
    }
    guard characters.hasPrefix(function), let number = UInt32(characters.dropFirst(function.count)), number > 0,
      let scalar = Unicode.Scalar(KeyCharacters.firstFunctionKey + number - 1)
    else {
      return characters
    }
    return String(Character(scalar))
  }
}
