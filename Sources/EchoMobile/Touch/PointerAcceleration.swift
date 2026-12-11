import CoreGraphics

/// How far Trackpad mode's pointer goes for a finger's travel: as far as the finger while it is slow, for aiming, and
/// up to three times as far when it is fast, for crossing the screen, as a Mac's own trackpad speeds its pointer up.
/// Starting values, to be set by feel on the device. Pure.
nonisolated enum PointerAcceleration {
  /// The finger's speed, in points a second, under which the pointer goes exactly as far as the finger.
  private static let slow: CGFloat = 150
  /// The finger's speed, in points a second, from which the pointer goes the farthest.
  private static let fast: CGFloat = 1_200
  /// The farthest the pointer goes for the finger's travel, as a multiple of it.
  private static let most: CGFloat = 3

  /// The gain at a finger's speed: 1 when slow, rising in a straight line to ``most`` when fast.
  ///
  /// - Parameter speed: The finger's speed, in points a second.
  /// - Returns: The gain.
  static func gain(speed: CGFloat) -> CGFloat {
    let share = min(max((speed - slow) / (fast - slow), 0), 1)
    return 1 + share * (most - 1)
  }
}
