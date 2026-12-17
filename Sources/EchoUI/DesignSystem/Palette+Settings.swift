import SwiftUI

extension Palette {
  /// The Mac's Settings' pane, under the page and around the sidebar: white in light, as System Settings'.
  static let settingsPane = adaptive(light: .white, dark: PlatformColor(hex: 0x1C1C1C))
  /// A group of rows on that pane: the light grey of macOS's own grouped form, a step off the pane either way.
  static let settingsGroup = adaptive(light: PlatformColor(hex: 0xF7F7F7), dark: PlatformColor(hex: 0x232323))
  /// The sidebar floating over the pane, its hairline edge and the soft shadow under it.
  static let settingsSidebar = adaptive(light: PlatformColor(hex: 0xEDEDED), dark: PlatformColor(hex: 0x2A2A2A))
  static let settingsSidebarEdge = adaptive(
    light: .black.withAlphaComponent(0.06),
    dark: .white.withAlphaComponent(0.06)
  )
  static let settingsSidebarShadow = Color.black.opacity(0.08)
  /// The search field at the sidebar's top.
  static let searchField = adaptive(light: .black.withAlphaComponent(0.05), dark: .white.withAlphaComponent(0.07))
  /// The keyboard's focus ring around a control drawn by hand, in the colour macOS draws its own in, which follows the
  /// accent; the accent on iOS.
  static let focusRing: Color = {
    #if os(macOS)
      Color(nsColor: .keyboardFocusIndicatorColor)
    #else
      Color.accentColor
    #endif
  }()
  /// The capsule the previous and next section's buttons stand in: white in light, as a toolbar's control; a faint
  /// wash in dark.
  static let stepFace = adaptive(light: .white, dark: .white.withAlphaComponent(0.08))
  /// A sidebar's chosen row while its window isn't the one in front, which macOS draws grey rather than in the accent.
  static let choiceResting = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.12))
  /// A panel of its own in Settings, as the control shortcut's: a group's face on the Mac; on iOS a step off the
  /// sheet's white in light, and the window's group in dark.
  static let panel = Platform.pick(
    mac: settingsGroup,
    mobile: adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: .white.withAlphaComponent(0.05))
  )
  /// The panel's edge: none on the Mac, where groups have none, and a hairline on iOS.
  static let panelStroke = Platform.pick(mac: .clear, mobile: groupStroke)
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
