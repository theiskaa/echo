import EchoWire

/// The keys of Echo's menus, wherever they show: one place, so a label never says one key and the binding answers
/// another, and the control shortcut never takes one of them.
package enum MenuKeys {
  package static let settings = MenuChord(",")
  package static let quit = MenuChord("q")
  package static let hide = MenuChord("h")
  package static let hideOthers = MenuChord("h", [.option, .command])
  package static let copy = MenuChord("c")
  package static let paste = MenuChord("v")
  package static let selectAll = MenuChord("a")
  package static let stats = MenuChord("i")
  /// Zoom In and Zoom Out: ⌘+, with ⌘= as a Mac's apps take it, and ⌘-.
  package static let zoomIn = MenuChord("+")
  package static let zoomInEqual = MenuChord("=")
  package static let zoomOut = MenuChord("-")
  package static let fit = MenuChord("0")
  package static let actualSize = MenuChord("1")
  package static let sidebar = MenuChord("s", [.control, .command])
  package static let fullScreen = MenuChord("f", [.control, .command])
  package static let minimize = MenuChord("m")
  package static let close = MenuChord("w")

  /// Whether a key is the paste, ⌘V: told by the character it types and its modifiers, whatever Caps Lock and Fn are,
  /// as a menu tells its own paste.
  ///
  /// - Parameters:
  ///   - characters: The key's characters, if it types any.
  ///   - modifiers: The modifiers it goes with.
  /// - Returns: Whether it is.
  package static func isPaste(_ characters: String?, _ modifiers: Modifiers) -> Bool {
    guard let characters, characters.count == 1, let key = characters.first else {
      return false
    }
    return MenuChord(key, modifiers) == paste
  }

  /// Every key of Echo's menus.
  package static let chords: Set<MenuChord> = [
    settings, quit, hide, hideOthers, copy, paste, selectAll, stats, zoomIn, zoomInEqual, zoomOut, fit, actualSize,
    sidebar, fullScreen, minimize, close,
  ]
}
