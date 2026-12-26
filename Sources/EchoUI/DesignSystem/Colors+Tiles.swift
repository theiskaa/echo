import SwiftUI

extension Colors {
  /// Settings' section icons, each from its top colour to its foot colour, the hue moving a little as it darkens, the
  /// same in light and dark. Grey for General; Keyboard's is a key's dark grey in the Mac's sidebar, and violet on iOS.
  static let tileGeneralTop = Color(hex: 0xA9B0B9)
  static let tileGeneralFoot = Color(hex: 0x7A818B)
  static let tileMacsTop = Color(hex: 0x4AA8FF)
  static let tileMacsFoot = Color(hex: 0x0E6CF2)
  static let tilePictureTop = Color(hex: 0x62DC7D)
  static let tilePictureFoot = Color(hex: 0x22AD49)
  static let tileKeyboardTop = Color(hex: Platform.pick(mac: 0x6A6E76, mobile: 0x8E89FF))
  static let tileKeyboardFoot = Color(hex: Platform.pick(mac: 0x3A3D44, mobile: 0x5A4DEA))
  static let tileTouchTop = Color(hex: 0xFFB54C)
  static let tileTouchFoot = Color(hex: 0xFF7A16)
  static let tilePermissionsTop = Color(hex: 0xFF9A5C)
  static let tilePermissionsFoot = Color(hex: 0xF0562B)
  /// Screen Recording's tile on its card in the Mac's Settings, in the red of a recording's light.
  static let tileRecordingTop = Color(hex: 0xFF7468)
  static let tileRecordingFoot = Color(hex: 0xEE3B30)
  /// Haptics' row, pink as Sounds & Haptics is in iOS's Settings.
  static let tileHapticsTop = Color(hex: 0xFF6E93)
  static let tileHapticsFoot = Color(hex: 0xE8275A)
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
