import SwiftUI

extension Palette {
  /// The command palette's card: an opaque ground under its glass, so nothing behind it, a busy picture or the list of
  /// Macs, ever shows through its rows, and the glass is left only its rim and shadow. White in light mode; in dark,
  /// the system's raised dark grey, a step above the dimmed page, so the card stands off it as a popover does.
  static let paletteCard = adaptive(light: .white, dark: paletteCardDark)

  /// A row's keys on the selection's accent: white, a step back from its name, as a menu's selected item writes them.
  static let paletteKeysOnAccent = Color.white.opacity(0.75)

  // The card's dark ground: the system's secondary background, raised, in dark mode.
  private static let paletteCardDark = PlatformColor(hex: 0x2C2C2E)
}
