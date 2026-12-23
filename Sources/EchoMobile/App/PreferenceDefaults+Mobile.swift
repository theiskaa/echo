import EchoFront

nonisolated extension PreferenceDefaults {
  /// iOS's: Save Energy and Zoom to Type on, and ⌘/; a control shortcut kept can't be one iOS keeps or one of Echo's
  /// menus' on iOS.
  static let mobile = PreferenceDefaults(
    saveEnergy: true,
    zoomsToType: true,
    controlShortcut: .standard,
    systemKeeps: ControlShortcut.iOSKept,
    ownKeys: MobileMenuKeys.chords,
    ownChords: PaletteShortcut.chords,
    introductionSteps: IntroductionProgress.mobile
  )
}
