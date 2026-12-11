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

  /// The modifiers a shortcut can hold, in macOS's order, each with its key on the row.
  static let modifiers: [(key: KeyRowKey, modifier: Modifiers)] = [
    (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
  ]

  /// What a shortcut that acts without asking does, which its form says under its keys.
  enum Warning: Equatable, Sendable {
    /// ⌥⇧⌘ with Delete: Finder empties the Trash without asking.
    case emptiesTrash
    /// ⌘F5: VoiceOver turns on or off.
    case voiceOver
  }

  /// What a chord does that cuts the person off from the Mac.
  enum CutOff: Equatable, Sendable {
    /// ⌃⌘Q: the Mac's screen locks, and Echo can't unlock it from here.
    case locks
    /// ⇧⌘Q or ⌥⇧⌘Q: the Mac logs out, which ends Echo there.
    case logsOut
  }

  // The chords that lock the Mac or log out of it, with Q.
  private static let cutOffs: [(modifiers: Modifiers, cut: CutOff)] = [
    ([.control, .command], .locks), ([.shift, .command], .logsOut), ([.option, .shift, .command], .logsOut),
  ]

  /// What one character typed with `held` would do if it cut the person off: the shared Mac types one character with
  /// a modifier held as the key that types it there, with ⇧ for a capital, and "q" in either case, or any character
  /// outside ASCII, which a layout without Latin letters can put on the Q key, may be Q.
  ///
  /// - Parameters:
  ///   - text: The text typed.
  ///   - held: The modifiers down on the Mac: the row's latches and a hardware keyboard's.
  /// - Returns: What it would do; nil for a chord that cuts nothing off, or text that goes as text.
  static func cutsOff(typing text: String, with held: Modifiers) -> CutOff? {
    guard text.count == 1, let character = text.first else {
      return nil
    }
    let chords: [Modifiers]
    switch character {
    case "q": chords = [held]
    case "Q": chords = [held.union(.shift)]
    case _ where !character.isASCII: chords = [held, held.union(.shift)]
    default: return nil
    }
    let shortcut: Modifiers = [.control, .option, .shift, .command]
    return chords.lazy
      .compactMap { chord in cutOffs.first { $0.modifiers == chord.intersection(shortcut) }?.cut }
      .first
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
    caps(shortcut)
      .joined()
  }

  /// A shortcut's keys one cap each, as the Mac's shortcut card draws them: "⌘", "F5".
  ///
  /// - Returns: Its caps.
  static func caps(_ shortcut: RowShortcut) -> [String] {
    KeyCharacters.symbolList(shortcut.modifiers) + [face(shortcut.key)]
  }

  /// A key as a shortcut writes it.
  ///
  /// - Returns: Its symbol or name.
  static func face(_ key: KeyRowKey) -> String {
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
    if shortcut.key == .delete, shortcut.modifiers == [.option, .shift, .command] {
      return .emptiesTrash
    }
    if shortcut.key == voiceOverKey, shortcut.modifiers == .command {
      return .voiceOver
    }
    return nil
  }

  // F5, which VoiceOver turns on and off with ⌘.
  private static let voiceOverKey = KeyRowKey.function(5)
}
