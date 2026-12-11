import SwiftUI

/// A section's icon before its row's name, as on the settings sheet's first page and in a form's rows.
enum IconLayout {
  /// A section's icon before its row's name, as on Settings' first page: its side and its symbol's size, which grow
  /// with text; the light rim's line; the glow of its colour under it, how strong, how soft and how far down; how
  /// strong its symbol's lesser parts are, as a laptop's screen or the disc round an i; and how strong the hairline
  /// shadow under the symbol is.
  static let icon: CGFloat = 29
  static let iconSymbol: CGFloat = 15
  static let iconRim: CGFloat = 1
  static let iconGlow = 0.3
  static let iconGlowRadius: CGFloat = 3
  static let iconGlowDrop: CGFloat = 1.5
  static let iconSymbolSoft = 0.5
  static let iconSymbolShadow = 0.18
}
