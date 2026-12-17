import EchoFront
import EchoWire

/// The keys that open the command palette: ⌘K wherever the keys stay on this device, shown on the menu's item, and ⌃⌘K
/// while controlling a Mac, as ⌘K then goes to the Mac. The stage catches ⌃⌘K as it catches the control shortcut, so
/// neither half of it reaches the Mac.
nonisolated enum PaletteShortcut {
  /// ⌘K, while Echo's own items show their keys.
  static let menu = MenuChord("k")
  /// ⌃⌘K, while the keys go to the Mac.
  static let menuControlling = MenuChord("k", [.control, .command])
  /// ⌃⌘K by where its key is, as the stage sees it.
  static let controlling = ControlShortcut(keyCode: KeyCode.k, character: "k", modifiers: [.control, .command])
  /// ⌘K and ⌃⌘K by where their key is, which the control shortcut can't be, whatever a layout types there: the stage
  /// catches the control shortcut by that place before either.
  static let chords: Set<KeyChord> = [
    KeyChord(keyCode: KeyCode.k, modifiers: .command), KeyChord(keyCode: KeyCode.k, modifiers: [.control, .command]),
  ]

  /// The palette item's key now.
  ///
  /// - Parameter showsKeys: Whether Echo's own items show their keys, as they don't while controlling.
  /// - Returns: ⌘K, or ⌃⌘K while the keys go to the Mac.
  static func chord(showsKeys: Bool) -> MenuChord {
    showsKeys ? menu : menuControlling
  }
}
