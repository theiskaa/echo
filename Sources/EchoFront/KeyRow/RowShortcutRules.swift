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
    /// ⌃⌘Q: the Mac's screen locks, which Echo can't unlock; never kept.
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
    caps(shortcut)
      .joined()
  }

  /// A shortcut's keys one cap each, as the Mac's shortcut card draws them: "⌘", "F5".
  ///
  /// - Returns: Its caps.
  package static func caps(_ shortcut: RowShortcut) -> [String] {
    KeyCharacters.symbolList(shortcut.modifiers) + [face(shortcut.key)]
  }

  /// A key as a shortcut writes it.
  ///
  /// - Returns: Its symbol or name.
  package static func face(_ key: KeyRowKey) -> String {
    switch key {
    case .escape: "Esc"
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
