import EchoModel
import EchoWire

/// The keys of the Mac's commands, on the panel shown while ⌘ is held and in the menu named for the Mac: each one's
/// letter and the modifiers it goes with, as a Mac's menus give them, and how they are written. A letter is typed as
/// the Mac's layout types it, so the command is the same on any layout. Pure.
package enum MacCommandKeys {
  /// A command's letter and its modifiers.
  ///
  /// - Parameter command: The command.
  /// - Returns: The letter; nil for Tab, which Switch App goes with. And the modifiers it goes with.
  package static func chord(_ command: MacCommand) -> (letter: Character?, modifiers: Modifiers) {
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
    case .minimize: ("m", .command)
    case .hideApp: ("h", .command)
    case .commandB: ("b", .command)
    case .quitApp: ("q", .command)
    case .switchApp: (nil, .command)
    case .screenshot: ("4", [.command, .shift])
    case .screenshotToolbar: ("5", [.command, .shift])
    }
  }

  /// Whether a command edits text, so while a line is written in Line it stays with the line and never reaches the Mac.
  ///
  /// - Parameter command: The command.
  /// - Returns: Whether it does.
  package static func editsText(_ command: MacCommand) -> Bool {
    switch command {
    case .undo, .redo, .cut, .copy, .paste, .selectAll: true
    case .find, .save, .newTab, .closeWindow, .minimize, .hideApp, .commandB, .quitApp, .switchApp, .screenshot,
      .screenshotToolbar:
      false
    }
  }

  /// A command's keys as a Mac's menu writes them: "⇧⌘Z".
  ///
  /// - Parameter command: The command.
  /// - Returns: Its keys.
  package static func written(_ command: MacCommand) -> String {
    let chord = chord(command)
    return KeyCharacters.symbols(chord.modifiers) + (chord.letter.map { $0.uppercased() } ?? tab)
  }

  // Tab as a menu writes it.
  private static let tab = "⇥"
}
