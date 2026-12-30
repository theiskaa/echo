import SwiftUI

extension Colors {
  /// The command palette's panel: opaque, so nothing behind it, a busy picture or the list of Macs, ever shows through
  /// its rows. White in light mode; in dark, the system's raised dark grey, a step above the dimmed window.
  static let paletteCard = adaptive(light: .white, dark: paletteCardDark)

  /// The lit row: a tint of the accent, its name keeping its own colour.
  static let paletteTint = adaptive(
    light: PlatformColor.controlAccentColor.withAlphaComponent(0.14),
    dark: PlatformColor.controlAccentColor.withAlphaComponent(0.32)
  )

  /// The light dim over the window behind the panel, which a tap closes it on; none on a Mac, where the panel floats
  /// over the window as Spotlight does, and a click outside it still closes it.
  static let paletteDim = Platform.pick(mac: Color.clear, mobile: Color.black.opacity(0.18))

  /// The rim of a key's cap among the hints at the panel's foot.
  static let paletteKeyRim = adaptive(
    light: .black.withAlphaComponent(0.25),
    dark: .white.withAlphaComponent(0.3)
  )

  /// The edge of a window's picture on the card of the Mac's windows.
  static let windowEdge = adaptive(light: .black.withAlphaComponent(0.14), dark: .white.withAlphaComponent(0.2))

  // The panel's dark ground: the system's secondary background, raised, in dark mode.
  private static let paletteCardDark = PlatformColor(hex: 0x2C2C2E)
}
