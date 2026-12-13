import EchoFront
import EchoUI
import EchoWire

/// The keys of the Mac's commands on the panel shown while ⌘ is held: each one's key and the modifiers it goes with,
/// as a Mac's menus give them, and how that key is written. Pure.
nonisolated enum MacCommandKeys {
  /// A command's key and its modifiers.
  ///
  /// - Parameter command: The command.
  /// - Returns: The key's code and the modifiers it goes with.
  static func chord(_ command: MacCommand) -> (code: UInt16, modifiers: Modifiers) {
    switch command {
    case .undo: (KeyCode.z, .command)
    case .redo: (KeyCode.z, [.command, .shift])
    case .cut: (KeyCode.x, .command)
    case .copy: (KeyCode.c, .command)
    case .paste: (KeyCode.v, .command)
    case .selectAll: (KeyCode.a, .command)
    case .find: (KeyCode.f, .command)
    case .save: (KeyCode.s, .command)
    case .newTab: (KeyCode.t, .command)
    case .closeWindow: (KeyCode.w, .command)
    case .quitApp: (KeyCode.q, .command)
    case .switchApp: (KeyCode.tab, .command)
    }
  }

  /// A command's keys as a Mac's menu writes them: "⇧⌘Z".
  ///
  /// - Parameter command: The command.
  /// - Returns: Its keys.
  static func written(_ command: MacCommand) -> String {
    let chord = chord(command)
    return KeyCharacters.symbols(chord.modifiers) + face(chord.code)
  }

  // A command's key as written: its letter, or ⇥ for Tab.
  private static func face(_ code: UInt16) -> String {
    switch code {
    case KeyCode.z: "Z"
    case KeyCode.x: "X"
    case KeyCode.c: "C"
    case KeyCode.v: "V"
    case KeyCode.a: "A"
    case KeyCode.f: "F"
    case KeyCode.s: "S"
    case KeyCode.t: "T"
    case KeyCode.w: "W"
    case KeyCode.q: "Q"
    case KeyCode.tab: "⇥"
    default: ""
    }
  }
}
