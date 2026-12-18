import SwiftUI

extension Colors {
  /// The clear border round the pad, as an opaque separator: 1.85 to 1 on the light page and 2.67 to 1 on
  /// the dark one; and the stronger one Increase Contrast asks for.
  static let padBorder = adaptive(light: PlatformColor(hex: 0xB4B4BA), dark: PlatformColor(hex: 0x5C5C62))
  static let padBorderStrong = adaptive(light: PlatformColor(hex: 0x8E8E93), dark: PlatformColor(hex: 0x7C7C82))
}
