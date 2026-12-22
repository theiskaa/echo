import SwiftUI

extension Colors {
  /// The clear border round the pad, as an opaque separator: about 1.5 to 1 on the light page and 2 to 1 on
  /// the dark one; and the stronger one Increase Contrast asks for.
  static let padBorder = adaptive(light: PlatformColor(hex: 0xC8C8CE), dark: PlatformColor(hex: 0x48484D))
  static let padBorderStrong = adaptive(light: PlatformColor(hex: 0x8E8E93), dark: PlatformColor(hex: 0x7C7C82))
  /// What a paused picture fades under while the pad below it says why: the page's own ground.
  static let pausedFade = page.opacity(PadSearchLayout.fade)
}
