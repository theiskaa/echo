import SwiftUI

extension Palette {
  /// The command palette's card over its glass: nearly opaque, so a busy picture behind never shows through its rows,
  /// the glass still at its edge.
  static let paletteCard = adaptive(
    light: PlatformColor.white.withAlphaComponent(0.88),
    dark: paletteCardDark.withAlphaComponent(0.9)
  )

  // The card's dark ground, the system's grouped list in dark mode.
  private static let paletteCardDark = PlatformColor(hex: 0x1C1C1E)
}
