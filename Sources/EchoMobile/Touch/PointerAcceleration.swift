import CoreGraphics

/// How far Trackpad mode's pointer goes for a finger's travel, in the Mac's own points, whatever the picture's size or
/// zoom: ``base`` of them for each point of glass while the finger is slow, for aiming, and up to three times as far
/// when it is fast, for crossing the screen, as a Mac's own trackpad speeds its pointer up. A phone's small picture
/// then aims as finely as an iPad's large one. Unmeasured. Pure.
nonisolated enum PointerAcceleration {
  /// The Mac's points a slow finger's point of glass moves the pointer: about what a point of the picture is at Fit on
  /// an iPad Air, so the pointer there goes about as far as the finger. On an upright phone at Fit, where a point of
  /// the picture is about four of the Mac's, it goes under half as far across the picture, which aims finely.
  static let base: CGFloat = 1.5
  /// The finger's speed, in points a second, under which the pointer goes ``base`` times as far as the finger.
  private static let slow: CGFloat = 150
  /// The finger's speed, in points a second, from which the pointer goes the farthest.
  private static let fast: CGFloat = 1_200
  /// The farthest the pointer goes for the finger's travel, as a multiple of ``base``.
  private static let most: CGFloat = 3

  /// How far the pointer goes for a finger's travel.
  ///
  /// - Parameters:
  ///   - travel: The finger's travel, in points on the glass.
  ///   - speed: The finger's speed, smoothed (``PointerSpeed``), in points a second.
  /// - Returns: The pointer's travel, in the Mac's points.
  static func travel(_ travel: CGPoint, speed: CGFloat) -> CGPoint {
    let gain = base * gain(speed: speed)
    return CGPoint(x: travel.x * gain, y: travel.y * gain)
  }

  /// The gain at a finger's speed: 1 when slow, rising in a straight line to ``most`` when fast.
  ///
  /// - Parameter speed: The finger's speed, in points a second.
  /// - Returns: The gain.
  static func gain(speed: CGFloat) -> CGFloat {
    let share = min(max((speed - slow) / (fast - slow), 0), 1)
    return 1 + share * (most - 1)
  }
}
