import EchoWire

/// The characters a Mac's keys that type nothing to read have, as AppKit and a menu's key equivalent give them, which
/// UIKit's names for the same keys, as `UIKeyInputUpArrow`, are read as on iOS, and how macOS writes keys and
/// modifiers.
package enum KeyCharacters {
  package static let escape = "\u{1b}"
  /// F1 to F35, in order.
  package static let firstFunctionKey: UInt32 = 0xF704
  static let lastFunctionKey: UInt32 = 0xF726

  /// The names and symbols macOS writes keys that type nothing to read as, those iOS would draw as pictures asked for
  /// as text.
  enum Written {
    static let escape = "Esc"
    static let tab = "⇥"
    static let returnKey = "↩\u{FE0E}"
    static let delete = "⌫"
    static let space = "Space"
    static let forwardDelete = "⌦"
    static let home = "↖\u{FE0E}"
    static let end = "↘\u{FE0E}"
    static let pageUp = "⇞"
    static let pageDown = "⇟"
    static let left = "←"
    static let right = "→"
    static let up = "↑"
    static let down = "↓"
  }

  /// The name or symbol macOS writes for each key that has one, by its character.
  static let names: [String: String] = [
    escape: Written.escape, " ": Written.space, "\t": Written.tab, "\r": Written.returnKey, "\u{3}": "⌤",
    "\u{7f}": Written.delete, "\u{F728}": Written.forwardDelete, "\u{F700}": Written.up, "\u{F701}": Written.down,
    "\u{F702}": Written.left, "\u{F703}": Written.right, "\u{F729}": Written.home, "\u{F72B}": Written.end,
    "\u{F72C}": Written.pageUp, "\u{F72D}": Written.pageDown, "\u{F746}": "Help", "\u{F727}": "Insert",
    "\u{F739}": "⌧",
  ]
  /// What a number pad key is written after, so it never reads as the number row's.
  static let keypad = "Keypad "

  /// The modifiers in the order macOS writes them: "fn⌃⌥⇧⌘".
  ///
  /// - Returns: Their symbols.
  package static func symbols(_ modifiers: Modifiers) -> String {
    symbolList(modifiers)
      .joined()
  }

  /// Each modifier's symbol, in the order macOS writes them: "fn", "⌃", "⌥", "⇧", "⌘".
  ///
  /// - Returns: Their symbols, one each.
  package static func symbolList(_ modifiers: Modifiers) -> [String] {
    let order: [(modifier: Modifiers, symbol: String)] = [
      (.function, "fn"), (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘"),
    ]
    return order.filter { modifiers.contains($0.modifier) }
      .map(\.symbol)
  }

  /// A key as macOS writes it: a name or symbol for a key that types nothing to read, F and its number for a function
  /// key, else its character, after "Keypad " on the number pad.
  ///
  /// - Parameters:
  ///   - character: The key's character with no modifier applied.
  ///   - keyCode: The key's code.
  /// - Returns: The key's name.
  package static func name(_ character: String, keyCode: UInt16) -> String {
    if let name = names[character] {
      return name
    }
    let functionKeys = firstFunctionKey...lastFunctionKey
    if let scalar = character.unicodeScalars.first, character.unicodeScalars.count == 1,
      functionKeys.contains(scalar.value)
    {
      return "F\(scalar.value - firstFunctionKey + 1)"
    }
    return (KeyCode.keypad.contains(keyCode) ? keypad : "") + character.uppercased()
  }
}
