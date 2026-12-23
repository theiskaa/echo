import EchoFront

extension PreferenceDefaults {
  /// The Mac's: Save Energy on, Zoom to Type off, as a Mac's window is often large enough at Fit, and ⌘Esc; a control
  /// shortcut kept can't be one macOS has on now or ships with, one of Echo's menus', or the palette's by its key.
  ///
  /// - Parameters:
  ///   - macOSKeeps: The shortcuts macOS has on now.
  ///   - setupDone: Whether the first window Echo had before its introduction was finished here.
  /// - Returns: The first values.
  static func mac(macOSKeeps: Set<KeyChord>, setupDone: Bool) -> PreferenceDefaults {
    PreferenceDefaults(
      saveEnergy: true,
      zoomsToType: false,
      controlShortcut: .standard,
      systemKeeps: macOSKeeps.union(ControlShortcut.macOSFallback),
      ownKeys: MenuKeys.macChords,
      ownChords: PaletteShortcut.chords,
      introductionSteps: IntroductionProgress.mac,
      usedBefore: setupDone
    )
  }
}
