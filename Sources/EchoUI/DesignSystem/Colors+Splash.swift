import SwiftUI

extension Colors {
  /// The splash's ground in the middle, the same in light and dark.
  static let splashMiddle = Color(hex: 0x1B1B1D)
  /// The splash's ground toward its corners.
  static let splashEdge = Color(hex: 0x0D0D0E)
  /// Echo's mark on the splash.
  static let splashMark = Color(hex: 0xF5F5F7)
  /// The splash's disc once it is over the page: the label colour.
  static let splashLabel = adaptive(light: PlatformColor(hex: 0x262626), dark: PlatformColor(hex: 0xF0F0F0))
}
