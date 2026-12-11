import EchoFront
import EchoUI
import EchoWire
import Foundation

/// The rules for the person's own shortcuts on the keys row: the keys one can hold, the modifiers, the name after its
/// keys as macOS writes them, "⌘←" or "⌥⇧⌘⌫", and the shortcuts that act without asking on the Mac, which are allowed
/// with a line saying so, as a key never asks before it acts. Pure.
nonisolated enum RowShortcutRules {
  /// The keys a shortcut can hold, in the order its menu lists them.
  static let keys: [KeyRowKey] =
    [
      .escape, .tab, .returnKey, .delete, .space, .forwardDelete, .home, .end, .pageUp, .pageDown, .left, .right,
      .up, .down,
    ] + KeyRowCatalog.functionKeys

  /// The modifiers a shortcut can hold, in macOS's order.
  static let modifiers: [Modifiers] = [.control, .option, .shift, .command]

  /// What a shortcut that acts without asking does, which its form says under its keys.
  enum Warning: Equatable, Sendable {
    /// ⌥⇧⌘ with Delete: Finder empties the Trash without asking.
    case emptiesTrash
    /// ⌘F5: VoiceOver turns on or off.
    case voiceOver
  }

  /// A shortcut's name: the one the person typed, or else its keys.
  ///
  /// - Returns: Its name.
  static func name(_ shortcut: RowShortcut) -> String {
    let typed = shortcut.name.trimmingCharacters(in: .whitespaces)
    return typed.isEmpty ? keys(shortcut) : typed
  }

  /// A shortcut's keys as macOS writes them: "⌘←", "⌥⇧⌘⌫", "⌘F5".
  ///
  /// - Returns: Its keys.
  static func keys(_ shortcut: RowShortcut) -> String {
    KeyCharacters.symbols(shortcut.modifiers.intersection(held)) + face(shortcut.key)
  }

  /// A key as a shortcut writes it.
  ///
  /// - Returns: Its symbol or name.
  static func face(_ key: KeyRowKey) -> String {
    switch key {
    case .escape: "⎋"
    case .tab: "⇥"
    case .returnKey: "↩"
    case .delete: "⌫"
    case .space: "Space"
    case .forwardDelete: "⌦"
    case .home: "↖"
    case .end: "↘"
    case .pageUp: "⇞"
    case .pageDown: "⇟"
    case .left: "←"
    case .right: "→"
    case .up: "↑"
    case .down: "↓"
    case .function(let number): "F\(number)"
    default: ""
    }
  }

  /// Whether a shortcut can be kept: its key is one a shortcut holds.
  ///
  /// - Returns: Whether it can.
  static func isValid(_ shortcut: RowShortcut) -> Bool {
    keys.contains(shortcut.key)
  }

  /// What a shortcut does on the Mac without asking, if it is one that does.
  ///
  /// - Returns: The warning; nil for none.
  static func warning(_ shortcut: RowShortcut) -> Warning? {
    let modifiers = shortcut.modifiers.intersection(held)
    if shortcut.key == .delete, modifiers == [.option, .shift, .command] {
      return .emptiesTrash
    }
    if shortcut.key == voiceOverKey, modifiers == .command {
      return .voiceOver
    }
    return nil
  }

  // F5, which VoiceOver turns on and off with ⌘.
  private static let voiceOverKey = KeyRowKey.function(5)
  // The modifiers a shortcut can hold, together.
  private static let held: Modifiers = [.control, .option, .shift, .command]
}
