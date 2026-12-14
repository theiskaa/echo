import SwiftUI

extension Palette {
  /// Settings' section icons, each from its top colour to its foot colour, the hue moving a little as it darkens, the
  /// same in light and dark. Grey for Sharing, the device's own settings.
  static let tileSharingTop = Color(hex: 0xA9B0B9)
  static let tileSharingFoot = Color(hex: 0x7A818B)
  static let tileMacsTop = Color(hex: 0x4AA8FF)
  static let tileMacsFoot = Color(hex: 0x0E6CF2)
  static let tilePictureTop = Color(hex: 0x62DC7D)
  static let tilePictureFoot = Color(hex: 0x22AD49)
  static let tileKeyboardTop = Color(hex: 0x8E89FF)
  static let tileKeyboardFoot = Color(hex: 0x5A4DEA)
  static let tileTouchTop = Color(hex: 0xFFB54C)
  static let tileTouchFoot = Color(hex: 0xFF7A16)
  /// A recording permission's row, red as Privacy and Security colours it.
  static let tileRecordingTop = Color(hex: 0xFF7A6E)
  static let tileRecordingFoot = Color(hex: 0xE5352B)
  /// A setting's row inside a page: a quiet grey.
  static let tileRowTop = Color(hex: 0xA3AAB3)
  static let tileRowFoot = Color(hex: 0x767D87)
  /// The sheen from an icon's top.
  static let tileSheen = Color.white.opacity(0.16)
  /// The rim's light along the top and its shade along the foot, stronger in dark so the edge holds on the ground.
  static let tileRimLight = adaptive(light: .white.withAlphaComponent(0.42), dark: .white.withAlphaComponent(0.5))
  static let tileRimShade = adaptive(light: .black.withAlphaComponent(0.12), dark: .black.withAlphaComponent(0.18))
  /// The white symbol's shadow on its icon.
  static let tileGlyphShadow = Color.black.opacity(0.22)
  /// An icon's shadow on its ground.
  static let tileShadow = adaptive(light: .black.withAlphaComponent(0.16), dark: .black.withAlphaComponent(0.45))
}
