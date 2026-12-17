import EchoFront
import EchoWire

extension MenuKeys {
  /// Zoom In as a US keyboard types ⌘+, recorded by its key: ⇧⌘=.
  static let zoomInTyped = MenuChord("=", [.shift, .command])
  /// Settings' sections in its sidebar's order, ⌘1 to ⌘N, and back and forward through those visited, ⌘[ and ⌘], as
  /// System Settings has them. They answer while Settings is key.
  static let settingsSections = SettingsPresenter.sections.indices.prefix(9)
    .map { MenuChord(Character("\($0 + 1)")) }
  static let settingsBack = MenuChord("[")
  static let settingsForward = MenuChord("]")
  /// Every key of Settings' items in the View menu.
  static let settingsChords = Set(settingsSections + [settingsBack, settingsForward])
  /// Every key of the Mac's menus, Zoom In as its key types it included, and the palette's two, none of which the
  /// control shortcut takes.
  static let macChords = chords.union(
    settingsChords.union([zoomInTyped, PaletteShortcut.menu, PaletteShortcut.menuControlling])
  )

  /// Whether a key is Zoom In or Zoom Out, as the View menu matches them: by the character it types, Shift or not.
  ///
  /// - Parameters:
  ///   - characters: The key's characters with no modifier but Shift applied, if it types any.
  ///   - modifiers: The modifiers it goes with.
  /// - Returns: Whether it is.
  static func zooms(_ characters: String?, _ modifiers: Modifiers) -> Bool {
    guard let characters, characters.count == 1, let key = characters.first else {
      return false
    }
    let chord = MenuChord(key, modifiers.subtracting(.shift))
    return [zoomIn, zoomInEqual, zoomOut].contains(chord)
  }
}
