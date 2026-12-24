import EchoModel
import EchoWire

/// The keys of the Mac's commands, on the panel shown while ⌘ is held and in the menu named for the Mac: each one's
/// key and the modifiers it goes with, as a Mac's menus give them, and how they are written. A letter is typed as
/// the Mac's layout types it, so the command is the same on any layout. Pure.
package enum MacCommandKeys {
  /// A key, a character typed as the Mac's layout types it or a key by its code, and the modifiers it goes with.
  package typealias Chord = (key: KeyRowKey, modifiers: Modifiers)

  /// Spotlight's keys.
  package static let spotlight: Chord = (.space, .command)

  /// A command's keys.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its key and its modifiers.
  package static func chord(_ command: MacCommand) -> Chord {
    switch command {
    case .undo: (.character("z"), .command)
    case .redo: (.character("z"), [.command, .shift])
    case .cut: (.character("x"), .command)
    case .copy: (.character("c"), .command)
    case .paste: (.character("v"), .command)
    case .selectAll: (.character("a"), .command)
    case .find: (.character("f"), .command)
    case .save: (.character("s"), .command)
    case .newTab: (.character("t"), .command)
    case .closeWindow: (.character("w"), .command)
    case .minimize: (.character("m"), .command)
    case .hideApp: (.character("h"), .command)
    case .commandB: (.character("b"), .command)
    case .quitApp: (.character("q"), .command)
    case .switchApp: (.tab, .command)
    case .screenshot: (.character("4"), [.command, .shift])
    case .screenshotToolbar: (.character("5"), [.command, .shift])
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
    return KeyCharacters.symbols(chord.modifiers) + RowShortcutRules.face(chord.key)
  }
}
