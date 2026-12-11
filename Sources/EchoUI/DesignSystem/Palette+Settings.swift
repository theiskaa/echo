import SwiftUI

extension Palette {
  /// A group of rows on the card, a step off the card's white in light; the window's group, in dark.
  static let groupOnCard = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  /// A code's modules: black in light and in dark, as a scanner reads them.
  static let codeDark = Color.black
  /// The tile under a code's modules: white in light and in dark.
  static let codeLight = Color.white
  /// The icons of Settings' sections where they are rows, as on iOS's first page: each section a system colour of its
  /// own, which is the icon's at its foot and keeps white symbols readable in light and dark. Grey for the device's
  /// own settings, as iOS's own Settings has it: General on iOS and Sharing on the Mac, which never show together.
  static let sectionNeutral = Color.gray
  static let sectionMacs = Color.blue
  static let sectionPicture = Color.green
  static let sectionKeyboard = Color.indigo
  static let sectionTouch = Color.orange
  static let sectionAbout = Color.purple
  /// How much of white an icon's colour takes at its top, as if lit softly from above.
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

  /// An icon's ground in `colour`: the colour at its foot, lighter at its top.
  static func iconGround(_ colour: Color) -> LinearGradient {
    LinearGradient(colors: [colour.mix(with: .white, by: iconSheen), colour], startPoint: .top, endPoint: .bottom)
  }
}
