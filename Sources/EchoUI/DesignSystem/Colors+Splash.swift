import SwiftUI

extension Colors {
  /// The splash's ground in the middle: white in light, near-black in dark. iOS's launch screen, the shell's
  /// LaunchGround, is halfway from it to ``splashEdge`` in each.
  static let splashMiddle = adaptive(light: .white, dark: PlatformColor(hex: 0x1B1B1D))
  /// The splash's ground toward its corners.
  static let splashEdge = adaptive(light: PlatformColor(hex: 0xEDEDF0), dark: PlatformColor(hex: 0x0D0D0E))
  /// Echo's mark on the splash.
  static let splashMark = adaptive(light: splashInk, dark: PlatformColor(hex: 0xF5F5F7))
  /// The splash's disc once it is over the page: the label colour.
  static let splashLabel = adaptive(light: splashInk, dark: PlatformColor(hex: 0xF0F0F0))

  // The label colour in light, made solid: black on iOS, and what the Mac's comes to on white, which shows through it.
  private static let splashInk = Platform.pick(mac: PlatformColor(hex: 0x262626), mobile: PlatformColor.black)
}
