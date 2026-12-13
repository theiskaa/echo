import EchoFront
import EchoUI
import EchoWire

/// The keys of the Mac's commands on the panel shown while ⌘ is held: each one's letter and the modifiers it goes
/// with, as a Mac's menus give them, and how they are written. A letter is typed as the Mac's layout types it, so the
/// command is the same on any layout. Pure.
nonisolated enum MacCommandKeys {
  /// A command's letter and its modifiers.
  ///
  /// - Parameter command: The command.
  /// - Returns: The letter; nil for Tab, which Switch App goes with. And the modifiers it goes with.
  static func chord(_ command: MacCommand) -> (letter: Character?, modifiers: Modifiers) {
    switch command {
    case .undo: ("z", .command)
    case .redo: ("z", [.command, .shift])
    case .cut: ("x", .command)
    case .copy: ("c", .command)
    case .paste: ("v", .command)
    case .selectAll: ("a", .command)
    case .find: ("f", .command)
    case .save: ("s", .command)
    case .newTab: ("t", .command)
    case .closeWindow: ("w", .command)
    case .quitApp: ("q", .command)
    case .switchApp: (nil, .command)
    }
  }

  /// A command's keys as a Mac's menu writes them: "⇧⌘Z".
  ///
  /// - Parameter command: The command.
  /// - Returns: Its keys.
  static func written(_ command: MacCommand) -> String {
    let chord = chord(command)
    return KeyCharacters.symbols(chord.modifiers) + (chord.letter.map { $0.uppercased() } ?? tab)
  }

  // Tab as a menu writes it.
  private static let tab = "⇥"
}
