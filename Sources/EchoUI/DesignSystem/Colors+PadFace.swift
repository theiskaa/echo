import SwiftUI

extension Colors {
  /// The clear border round the textured pad, as an opaque separator: 1.85 to 1 on the light page and 2.67 to 1 on
  /// the dark one; and the stronger one Increase Contrast asks for.
  static let padBorder = adaptive(light: PlatformColor(hex: 0xB4B4BA), dark: PlatformColor(hex: 0x5C5C62))
  static let padBorderStrong = adaptive(light: PlatformColor(hex: 0x8E8E93), dark: PlatformColor(hex: 0x7C7C82))
  /// How strong each texture's marks are at most, dark ink on the light pad and light on the dark one.
  static let padTextureGrain = (light: 0.13, dark: 0.15)
  static let padTextureDots = (light: 0.2, dark: 0.22)
  static let padTextureLines = (light: 0.08, dark: 0.1)
  static let padTextureEtched = (light: 0.2, dark: 0.22)
}
