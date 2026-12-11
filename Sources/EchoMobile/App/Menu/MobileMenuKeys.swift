import EchoFront

/// The keys of the menu items only iOS has: Switch Apps and Spotlight on the Mac, which take ⌥Tab and ⌥Space while
/// those are remapped, with ⇧⌥Tab stepping the Mac's switcher back. One place, so the menu, the remaps and the control
/// shortcut's refusal agree.
nonisolated enum MobileMenuKeys {
  static let switchApps = MenuChord("\t", .option)
  static let switchAppsBack = MenuChord("\t", [.shift, .option])
  static let spotlight = MenuChord(" ", .option)
  /// Zoom In and Zoom Out, while watching: ⌘+, with ⌘= as a Mac's apps take it, and ⌘−.
  static let zoomIn = MenuChord("+")
  static let zoomInEqual = MenuChord("=")
  static let zoomOut = MenuChord("-")

  /// Every key of Echo's menus on iOS: the Mac's and these, whatever the remap switch says, so the control shortcut is
  /// never one of them.
  static let chords = MenuKeys.chords.union([switchApps, switchAppsBack, spotlight, zoomIn, zoomInEqual, zoomOut])
}
