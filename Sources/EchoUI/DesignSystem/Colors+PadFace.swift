import SwiftUI

extension Colors {
  /// The slab's top face, lighter at its top than its foot as light from above falls on machined glass.
  static let padSlabTop = adaptive(light: PlatformColor(hex: 0xFFFFFF), dark: PlatformColor(hex: 0x36363C))
  static let padSlabFoot = adaptive(light: PlatformColor(hex: 0xF4F4F7), dark: PlatformColor(hex: 0x27272B))
  /// The slab's side under its face: silver aluminium in light, space grey in dark, so it reads as a made edge.
  static let padSlabSide = adaptive(light: PlatformColor(hex: 0xC4C4CB), dark: PlatformColor(hex: 0x56565D))
  /// The light along the top of the slab's face.
  static let padSlabShine = adaptive(light: .white, dark: .white.withAlphaComponent(0.3))
  /// The slab's shadow on the page, and its tight one where it meets it.
  static let padSlabShadow = adaptive(light: .black.withAlphaComponent(0.14), dark: .black.withAlphaComponent(0.7))
  static let padSlabContact = adaptive(light: .black.withAlphaComponent(0.12), dark: .black.withAlphaComponent(0.5))
  /// The slab's hairline round its face.
  static let padSlabEdge = adaptive(light: .black.withAlphaComponent(0.08), dark: .white.withAlphaComponent(0.08))
  /// The tint Liquid Glass takes as the pad: a cool grey in light, which the glass lifts to a frosted pane, and a
  /// breath of light in dark.
  static let padGlassTint = adaptive(light: glassTintLight, dark: .white.withAlphaComponent(0.05))
  private static let glassTintLight = PlatformColor(hex: 0xB9B9C3)
    .withAlphaComponent(0.55)
  /// What the glass lies over, so it has light to bend at its rim: a soft fall from a lit top to a deeper foot.
  static let padGlassUnderTop = adaptive(light: PlatformColor(hex: 0xEDEDF2), dark: PlatformColor(hex: 0x3A3A40))
  static let padGlassUnderFoot = adaptive(light: PlatformColor(hex: 0xD3D3DB), dark: PlatformColor(hex: 0x1C1C20))
  /// The light the glass's rim catches.
  static let padGlassRim = adaptive(light: .white, dark: .white.withAlphaComponent(0.45))
  /// The glass's shadow on the page.
  static let padGlassShadow = adaptive(light: .black.withAlphaComponent(0.12), dark: .black.withAlphaComponent(0.6))
  /// The glass's hairline round it.
  static let padGlassEdge = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.12))
  /// The well's floor, a step deeper than the page it is sunk in.
  static let padWellFloor = adaptive(light: PlatformColor(hex: 0xE2E2E7), dark: PlatformColor(hex: 0x050506))
  /// The shade inside the well's top edge, where the page overhangs it.
  static let padWellShade = adaptive(light: .black.withAlphaComponent(0.22), dark: .black)
  /// The light along the well's lower lip, where its chamfer catches it.
  static let padWellLip = adaptive(light: .white, dark: .white.withAlphaComponent(0.24))
  /// The well's hairline round its rim.
  static let padWellEdge = adaptive(light: .black.withAlphaComponent(0.08), dark: .white.withAlphaComponent(0.1))
}
