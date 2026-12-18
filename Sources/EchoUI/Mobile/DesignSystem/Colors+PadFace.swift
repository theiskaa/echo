import SwiftUI

extension Colors {
  /// The clear border round the pad, as an opaque separator: 1.85 to 1 on the light page and 2.67 to 1 on
  /// the dark one; and the stronger one Increase Contrast asks for.
  static let padBorder = adaptive(light: PlatformColor(hex: 0xB4B4BA), dark: PlatformColor(hex: 0x5C5C62))
  static let padBorderStrong = adaptive(light: PlatformColor(hex: 0x8E8E93), dark: PlatformColor(hex: 0x7C7C82))
  /// How strong the etching's specks are at most, dark ink on the light pad and light on the dark one.
  static let padEtching = (light: 0.2, dark: 0.22)
  /// The flat tint a click gives the pad's face for a moment: the system's blue, a little stronger in dark.
  static let padPressTint = adaptive(light: pressLight, dark: pressDark)
  private static let pressLight = PlatformColor.systemBlue
    .withAlphaComponent(0.12)
  private static let pressDark = PlatformColor.systemBlue
    .withAlphaComponent(0.2)
}
