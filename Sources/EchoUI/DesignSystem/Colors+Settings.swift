import SwiftUI

extension Colors {
  /// The Mac's Settings: the sidebar's ground, the page's, a group's on it, and the row chosen in the sidebar.
  static let settingsSidebar = adaptive(light: PlatformColor(hex: 0xF3F4F6), dark: PlatformColor(hex: 0x111317))
  static let settingsPage = adaptive(light: .white, dark: PlatformColor(hex: 0x0C0E11))
  static let settingsGroup = adaptive(light: PlatformColor(hex: 0xF6F7F8), dark: PlatformColor(hex: 0x15171B))
  static let settingsChosen = adaptive(light: PlatformColor(hex: 0xE3E5E9), dark: PlatformColor(hex: 0x24282E))
  /// This Mac at the sidebar's top while its page isn't shown: a step off the sidebar.
  static let settingsThisMac = adaptive(light: .white, dark: PlatformColor(hex: 0x1A1D22))
  /// On, where a permission is allowed: a wash of ``live`` behind the word.
  static let onSoft = adaptive(
    light: PlatformColor.systemGreen.withAlphaComponent(0.16),
    dark: PlatformColor.systemGreen.withAlphaComponent(0.18)
  )
  /// The same, under the pointer or held.
  static let onHeld = adaptive(
    light: PlatformColor.systemGreen.withAlphaComponent(0.26),
    dark: PlatformColor.systemGreen.withAlphaComponent(0.3)
  )
  /// What stands for another Mac's picture under the sample stats: dark in light too, as the stats are drawn to be
  /// read over a picture and not on a white page.
  static let settingsPicture = adaptive(light: PlatformColor(hex: 0x2A2D33), dark: PlatformColor(hex: 0x0C0E11))
  /// A key's face where the control shortcut is drawn as large as real keys: a step off the group, as a card's is
  /// lost on it in dark.
  static let settingsKey = adaptive(light: .white, dark: PlatformColor(hex: 0x24282E))
  /// The capsule Back and Forward stand in.
  static let settingsSteps = adaptive(light: PlatformColor(hex: 0xF3F4F6), dark: PlatformColor(hex: 0x24272C))
  /// A panel of its own in Settings on iOS, as the control shortcut's: a step off the sheet's white in light, and the
  /// window's group in dark.
  static let panel = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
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
