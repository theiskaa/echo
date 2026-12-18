import SwiftUI

extension Colors {
  /// The slab's face: cool silver-white glass in light, black glass in dark, a touch lighter at its top.
  static let padSlabTop = adaptive(light: PlatformColor(hex: 0xF8F9FC), dark: PlatformColor(hex: 0x0A0A0C))
  static let padSlabFoot = adaptive(light: PlatformColor(hex: 0xDCDFE6), dark: PlatformColor(hex: 0x000000))
  /// The slab's machined chamfer, lit along its top and shaded along its lower lip: bright aluminium in light, space
  /// grey in dark.
  static let padChamferLit = adaptive(light: PlatformColor(hex: 0xFFFFFF), dark: PlatformColor(hex: 0xBDBDC5))
  static let padChamferMid = adaptive(light: PlatformColor(hex: 0xBBBEC6), dark: PlatformColor(hex: 0x74747C))
  static let padChamferLip = adaptive(light: PlatformColor(hex: 0x8A8D95), dark: PlatformColor(hex: 0x4E4E55))
  /// The faint band of light across the slab's glass.
  static let padSlabSheen = adaptive(light: .white.withAlphaComponent(0.45), dark: .white.withAlphaComponent(0.04))
  /// The slab's shadow on the page, and its tight one where it meets it.
  static let padSlabShadow = adaptive(light: .black.withAlphaComponent(0.26), dark: .black.withAlphaComponent(0.85))
  static let padSlabContact = adaptive(light: .black.withAlphaComponent(0.3), dark: .black)
  /// The crisp line round the slab's outside.
  static let padSlabEdge = adaptive(light: .black.withAlphaComponent(0.2), dark: .black.withAlphaComponent(0.8))
  /// The tray the glass rests in: a soft fall from a lit top to a deeper foot, which the glass bends at its rim.
  static let padGlassTrayTop = adaptive(light: PlatformColor(hex: 0xD9DBE3), dark: PlatformColor(hex: 0x3A3A41))
  static let padGlassTrayFoot = adaptive(light: PlatformColor(hex: 0xBDC0CB), dark: PlatformColor(hex: 0x1A1A1E))
  /// The tint Liquid Glass takes as the pad: a cool grey in light, which the glass lifts to a frosted pane, and a
  /// breath of light in dark; and the light its rim catches.
  static let padGlassTint = adaptive(light: glassTintLight, dark: .white.withAlphaComponent(0.08))
  private static let glassTintLight = PlatformColor(hex: 0xA9ABB8)
    .withAlphaComponent(0.7)
  static let padGlassRim = adaptive(light: .white, dark: .white.withAlphaComponent(0.6))
  /// The tray's shadow on the page.
  static let padGlassShadow = adaptive(light: .black.withAlphaComponent(0.2), dark: .black.withAlphaComponent(0.8))
  /// The crisp line round the tray.
  static let padGlassEdge = adaptive(light: .black.withAlphaComponent(0.18), dark: .white.withAlphaComponent(0.16))
  /// The well's floor, distinctly deeper than the page it is sunk in.
  static let padWellFloor = adaptive(light: PlatformColor(hex: 0xD2D4DB), dark: PlatformColor(hex: 0x040405))
  /// The shade inside the well's top edge, where the page overhangs it.
  static let padWellShade = adaptive(light: .black.withAlphaComponent(0.4), dark: .black)
  /// The light along the well's lower lip, where its chamfer catches it.
  static let padWellLip = adaptive(light: .white, dark: .white.withAlphaComponent(0.4))
  /// The well's crisp rim, darkest along its top.
  static let padWellRimTop = adaptive(light: .black.withAlphaComponent(0.42), dark: .black)
  static let padWellRimFoot = adaptive(light: .black.withAlphaComponent(0.12), dark: .white.withAlphaComponent(0.12))
}
