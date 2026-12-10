import SwiftUI

extension Palette {
  /// A group of rows on the card, a step off the card's white in light; the window's group, in dark.
  static let groupOnCard = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  /// The icons of Settings' sections where they are rows, as on iOS's first page, each section its own colour, which
  /// is the icon's at its foot: grey for the device's own settings, as iOS's own Settings has it; blue for the Macs;
  /// graphite for the keyboard, a dark key with light legends; indigo for touch; green for the picture; and a
  /// blue-grey for the app.
  static let sectionNeutral = Color.gray
  static let sectionMacs = Color.blue
  static let sectionKeyboard = Color(hex: 0x2C2C2E)
  static let sectionTouch = Color.indigo
  static let sectionPicture = Color.green
  static let sectionAbout = Color(hex: 0x56728A)
  /// How much of white an icon's colour takes at its top, as if lit from above.
  static let iconSheen = 0.28
  /// The light rim round an icon, strongest at its top.
  static let iconRim = LinearGradient(
    colors: [.white.opacity(0.45), .white.opacity(0.08)],
    startPoint: .top,
    endPoint: .bottom
  )
  /// The light on a choice's tile from above, over its ground: strongest at its top, gone by its foot.
  static let choiceLight = LinearGradient(
    colors: [
      adaptive(light: .white.withAlphaComponent(0.45), dark: .white.withAlphaComponent(0.06)),
      .white.opacity(0),
    ],
    startPoint: .top,
    endPoint: .bottom
  )

  /// An icon's ground in `colour`: the colour at its foot, lighter at its top.
  static func iconGround(_ colour: Color) -> LinearGradient {
    LinearGradient(colors: [colour.mix(with: .white, by: iconSheen), colour], startPoint: .top, endPoint: .bottom)
  }
}
