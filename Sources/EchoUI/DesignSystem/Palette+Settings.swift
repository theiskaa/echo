import SwiftUI

extension Palette {
  /// The Mac's Settings' one ground, under the sidebar and the page alike, which its groups stand off.
  static let settingsGround = adaptive(light: PlatformColor(hex: 0xF2F2F4), dark: PlatformColor(hex: 0x161618))
  /// A group of rows on that ground: white in light, a step up from it in dark.
  static let settingsGroup = adaptive(light: .white, dark: PlatformColor(hex: 0x252528))
  /// Its hairline edge.
  static let settingsGroupStroke = adaptive(
    light: .black.withAlphaComponent(0.05),
    dark: .white.withAlphaComponent(0.05)
  )
  /// The faint shadow it stands on, in light only.
  static let settingsGroupShadow = adaptive(light: .black.withAlphaComponent(0.04), dark: .clear)
  /// A panel of its own in Settings, as the control shortcut's: a group's face on the Mac; on iOS a step off the
  /// sheet's white in light, and the window's group in dark.
  static let panel = Platform.pick(
    mac: settingsGroup,
    mobile: adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  )
  /// The panel's edge.
  static let panelStroke = Platform.pick(mac: settingsGroupStroke, mobile: groupStroke)
  /// The panel's shadow: a group's on the Mac, none on iOS.
  static let panelShadow = Platform.pick(mac: settingsGroupShadow, mobile: .clear)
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
