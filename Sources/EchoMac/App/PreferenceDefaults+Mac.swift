import EchoFront

extension PreferenceDefaults {
  /// The Mac's: Save Energy on, Zoom to Type off, as a Mac's window is often large enough at Fit, and ⌘Esc; a control
  /// shortcut kept can't be one macOS has on now or ships with, one of Echo's menus', or the palette's by its key.
  ///
  /// - Parameter macOSKeeps: The shortcuts macOS has on now.
  /// - Returns: The first values.
  static func mac(macOSKeeps: Set<KeyChord>) -> PreferenceDefaults {
    PreferenceDefaults(
      saveEnergy: true,
      zoomsToType: false,
      controlShortcut: .standard,
      systemKeeps: macOSKeeps.union(ControlShortcut.macOSFallback),
      ownKeys: MenuKeys.macChords,
      ownChords: PaletteShortcut.chords
    )
  }
}
