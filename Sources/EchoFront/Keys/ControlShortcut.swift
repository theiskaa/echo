import EchoWire

/// The shortcut that takes control and gives it back: ⌘Esc on a Mac and ⌘/ on iOS, unless the person chose another in
/// Settings. It stays this device's while every other key goes to the other Mac, so it needs ⌘, ⌃ or ⌥, and it can't
/// be one the system or Echo's own menus already answer. It is told apart by where its key is, as the Mac's tap and
/// picture and iOS's stage see keys; its character only names it and shows it in the menu.
package struct ControlShortcut: Equatable, Sendable {
  /// Why a shortcut can't take control.
  package enum Refusal: Equatable, Sendable {
    /// It has no ⌘, ⌃ or ⌥: a bare key, or one with Shift or Fn alone, must reach the other Mac.
    case needsModifier
    /// The system keeps it for itself, as macOS keeps ⌘Tab and ⌘Space.
    case systemKeeps
    /// One of Echo's menus already answers it.
    case echoUses
  }

  /// The key's code, as AppKit's and the event tap's events give it.
  package let keyCode: UInt16
  /// The key's character with no modifier applied, as a menu's key equivalent has it: "\u{1b}" for Esc, "c" for C.
  package let character: String
  /// The modifiers held with it: Caps Lock never, and Fn only on a key whose events don't carry it anyway.
  package let modifiers: Modifiers

  /// Creates a shortcut, keeping only the modifiers that tell it apart.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - character: The key's character with no modifier applied.
  ///   - modifiers: The modifiers held.
  package init(keyCode: UInt16, character: String, modifiers: Modifiers) {
    self.keyCode = keyCode
    self.character = character.lowercased()
    self.modifiers = KeyChord(keyCode: keyCode, modifiers: modifiers).modifiers
  }

  /// The shortcut by where its key is.
  package var keyChord: KeyChord {
    KeyChord(keyCode: keyCode, modifiers: modifiers)
  }

  /// Why the shortcut can't take control, or nil when it can.
  ///
  /// - Parameters:
  ///   - kept: The shortcuts the system keeps for itself: those it has on now, as far as they can be read, with those
  ///     it ships with.
  ///   - ownKeys: The keys of Echo's own menus, which the shortcut can't be either.
  ///   - ownChords: Echo's own shortcuts told by where their key is, as the palette's, caught by that place whatever
  ///     the layout types there, which the shortcut can't be either.
  /// - Returns: The refusal.
  package func refusal(kept: Set<KeyChord>, ownKeys: Set<MenuChord>, ownChords: Set<KeyChord> = []) -> Refusal? {
    if modifiers.isDisjoint(with: [.command, .control, .option]) {
      return .needsModifier
    }
    if kept.contains(keyChord) {
      return .systemKeeps
    }
    if ownChords.contains(keyChord) {
      return .echoUses
    }
    guard character.count == 1, let key = character.first else {
      return nil
    }
    return ownKeys.contains(MenuChord(key, modifiers)) ? .echoUses : nil
  }

  /// Whether a key going down or up is this shortcut, whatever Caps Lock is, and Fn on a key that carries it.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - modifiers: The modifiers held.
  /// - Returns: Whether it is.
  package func matches(_ code: UInt16, _ modifiers: Modifiers) -> Bool {
    KeyChord(keyCode: code, modifiers: modifiers) == keyChord
  }

  /// The shortcut as a menu or help writes it: "⌘Esc", "⌃⌥C".
  package var shown: String {
    KeyCharacters.symbols(modifiers) + KeyCharacters.name(character, keyCode: keyCode)
  }

  /// The shortcut as a key cap writes it, the key apart from its modifiers: "⌘ Esc".
  package var capped: String {
    KeyCharacters.symbols(modifiers) + " " + KeyCharacters.name(character, keyCode: keyCode)
  }

  /// The shortcut as keys on a keyboard, one for each modifier and one for the key: "⌘", "Esc".
  package var keys: [String] {
    KeyCharacters.symbolList(modifiers) + [KeyCharacters.name(character, keyCode: keyCode)]
  }
}

// Kept in each app's user defaults: the modifiers by their bits.
extension ControlShortcut: Codable {
  private enum CodingKeys: String, CodingKey {
    case keyCode
    case character
    case modifiers
  }

  package init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      keyCode: try container.decode(UInt16.self, forKey: .keyCode),
      character: try container.decode(String.self, forKey: .character),
      modifiers: Modifiers(rawValue: try container.decode(UInt8.self, forKey: .modifiers))
    )
  }

  package func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(keyCode, forKey: .keyCode)
    try container.encode(character, forKey: .character)
    try container.encode(modifiers.rawValue, forKey: .modifiers)
  }
}
