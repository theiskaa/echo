import EchoLink
import EchoModel
import EchoWire
import Foundation

/// The rules for the person's own shortcuts on the keys row: the keys one can hold, the modifiers, the name after its
/// keys as macOS writes them, "⌘←", "⌥⇧⌘⌫" or "⇧⌘5", and the shortcuts that act without asking on the Mac, which are
/// allowed with a line saying so, as a key never asks before it acts; those that lock the Mac or log out of it, which
/// would cut the person off, can't be kept. Pure.
package enum RowShortcutRules {
  /// The keys a shortcut can hold, in the order its menu lists them.
  package static let keys: [KeyRowKey] =
    [
      .escape, .tab, .returnKey, .delete, .space, .forwardDelete, .home, .end, .pageUp, .pageDown, .left, .right,
      .up, .down,
    ] + KeyRowCatalog.functionKeys + characters.map(KeyRowKey.character)

  // The letters, digits and punctuation of a US keyboard, each as it types with no modifier held. The shared Mac types
  // each as its own layout does, so a shortcut named by its character is the same shortcut on any layout.
  private static let characters = Array("abcdefghijklmnopqrstuvwxyz0123456789-=[]\\;',./`")

  /// The modifiers a shortcut can hold, in macOS's order, each with its key on the row.
  package static let modifiers: [(key: KeyRowKey, modifier: Modifiers)] = [
    (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
  ]

  /// What a shortcut that acts without asking does, which its form says under its keys.
  package enum Warning: Equatable, Sendable {
    /// ⌥⇧⌘ with Delete: Finder empties the Trash without asking.
    case emptiesTrash
    /// ⌘F5: VoiceOver turns on or off.
    case voiceOver
    /// ⌃⌘Q: the Mac's screen locks, which cuts the person off until it is unlocked; never kept.
    case locks
    /// ⇧⌘Q or ⌥⇧⌘Q: the Mac logs out, which ends Echo there; never kept.
    case logsOut
  }

  /// A shortcut's name: the one the person typed, or else its keys.
  ///
  /// - Returns: Its name.
  package static func name(_ shortcut: RowShortcut) -> String {
    let typed = shortcut.name.trimmingCharacters(in: .whitespaces)
    return typed.isEmpty ? keys(shortcut) : typed
  }

  /// A shortcut's keys as macOS writes them: "⌘←", "⌥⇧⌘⌫", "⌘F5".
  ///
  /// - Returns: Its keys.
  package static func keys(_ shortcut: RowShortcut) -> String {
    KeyCharacters.symbols(shortcut.modifiers) + face(shortcut.key)
  }

  // The most characters a key on the row shows on one line. Not measured.
  private static let longestLine = 3

  /// What a shortcut's key on the row shows: its keys on one line, or, of more than three characters, its modifiers
  /// over its key, as on one line those shrink until nobody can read them.
  ///
  /// - Returns: The face.
  package static func shown(_ shortcut: RowShortcut) -> KeyRowFace {
    let (modifiers, key) = (KeyCharacters.symbols(shortcut.modifiers), face(shortcut.key))
    let isLong = modifiers.count + key.count > longestLine
    return isLong && !modifiers.isEmpty ? .shortcut(modifiers: modifiers, key: key) : .word(modifiers + key)
  }

  /// A key as a shortcut writes it.
  ///
  /// - Returns: Its symbol or name.
  package static func face(_ key: KeyRowKey) -> String {
    switch key {
    case .escape: KeyCharacters.Written.escape
    case .tab: KeyCharacters.Written.tab
    case .returnKey: KeyCharacters.Written.returnKey
    case .delete: KeyCharacters.Written.delete
    case .space: KeyCharacters.Written.space
    case .forwardDelete: KeyCharacters.Written.forwardDelete
    case .home: KeyCharacters.Written.home
    case .end: KeyCharacters.Written.end
    case .pageUp: KeyCharacters.Written.pageUp
    case .pageDown: KeyCharacters.Written.pageDown
    case .left: KeyCharacters.Written.left
    case .right: KeyCharacters.Written.right
    case .up: KeyCharacters.Written.up
    case .down: KeyCharacters.Written.down
    case .function(let number): "F\(number)"
    case .character(let character): character.uppercased()
    default: ""
    }
  }

  /// Whether a shortcut can be kept: its key is one a shortcut holds, and it neither locks the Mac nor logs out of it.
  ///
  /// - Returns: Whether it can.
  package static func isValid(_ shortcut: RowShortcut) -> Bool {
    keys.contains(shortcut.key) && cutOff(shortcut) == nil
  }

  /// What a shortcut does on the Mac without asking, if it is one that does.
  ///
  /// - Returns: The warning; nil for none.
  package static func warning(_ shortcut: RowShortcut) -> Warning? {
    switch cutOff(shortcut) {
    case .locks: return .locks
    case .logsOut: return .logsOut
    case nil: break
    }
    if shortcut.key == .delete, shortcut.modifiers == [.option, .shift, .command] {
      return .emptiesTrash
    }
    if shortcut.key == voiceOverKey, shortcut.modifiers == .command {
      return .voiceOver
    }
    return nil
  }

  // What a shortcut of a character does that cuts the person off from the Mac, as the Mac's layout types it.
  private static func cutOff(_ shortcut: RowShortcut) -> CutOff? {
    guard case .character(let character) = shortcut.key else {
      return nil
    }
    return CommittedText.cutsOff(typing: String(character), with: shortcut.modifiers)
  }

  // F5, which VoiceOver turns on and off with ⌘.
  private static let voiceOverKey = KeyRowKey.function(5)
}
