import SwiftUI

extension Palette {
  /// A group of rows on the card, a step off the card's white in light; the window's group, in dark.
  static let groupOnCard = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  /// A code's modules and the mark in its middle: the app icon's ink, in light and in dark, as a scanner reads them.
  static let codeDark = AppIconLayout.ink
  /// The tile under a code's modules: white in light and in dark.
  static let codeLight = Color.white
  /// How much of white a pointing choice's colour takes at its top, as if lit softly from above.
  static let iconSheen = 0.14
  /// The light on a choice's tile from above, over its ground: strongest at its top, gone by its foot.
  static let choiceLight = LinearGradient(
    colors: [
      adaptive(light: .white.withAlphaComponent(0.45), dark: .white.withAlphaComponent(0.06)),
      .white.opacity(0),
    ],
    startPoint: .top,
    endPoint: .bottom
  )

  /// A pointing choice's ground in `colour`: the colour at its foot, lighter at its top.
  static func iconGround(_ colour: Color) -> LinearGradient {
    LinearGradient(colors: [colour.mix(with: .white, by: iconSheen), colour], startPoint: .top, endPoint: .bottom)
  }
}
