import CoreGraphics

/// What plays a haptic on the device, and readies one ahead of a moment that can't wait: a seam, the live one UIKit's.
struct HapticPlayer {
  /// Readies the haptic, so the next one plays without delay.
  var prepare: (Haptic) -> Void
  /// Plays the haptic, an impact at the strength given, of its full one.
  var play: (Haptic, CGFloat) -> Void

  /// Plays nothing.
  static let none = HapticPlayer(prepare: { _ in }, play: { _, _ in })
}
