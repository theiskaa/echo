import EchoFront

/// The keys of the menu items only iOS has: Switch Apps and Spotlight on the Mac, which take ⌥Tab and ⌥Space while
/// those are remapped, with ⇧⌥Tab stepping the Mac's switcher back, and the command palette's ⌘K and ⌃⌘K. One place,
/// so the menu, the remaps and the control shortcut's refusal agree.
nonisolated enum MobileMenuKeys {
  static let switchApps = MenuChord("\t", .option)
  static let switchAppsBack = MenuChord("\t", [.shift, .option])
  static let spotlight = MenuChord(" ", .option)
  /// Zoom In and Zoom Out, while watching, as on a Mac.
  static let zoomIn = MenuKeys.zoomIn
  static let zoomInEqual = MenuKeys.zoomInEqual
  static let zoomOut = MenuKeys.zoomOut

  /// Every key of Echo's menus on iOS: the Mac's and these, whatever the remap switch says, so the control shortcut is
  /// never one of them.
  static let chords = MenuKeys.chords.union([
    switchApps, switchAppsBack, spotlight, zoomIn, zoomInEqual, zoomOut, PaletteShortcut.menu,
    PaletteShortcut.menuControlling,
  ])
}
