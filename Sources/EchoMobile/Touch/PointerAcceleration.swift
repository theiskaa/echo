import CoreGraphics

/// How far Trackpad mode's pointer goes for a finger's travel. A swipe across the room the finger moves in, the pad
/// where one shows and the whole stage where none does, crosses a share of the Mac's display, whatever the room's size,
/// the picture's or its zoom, so a phone crosses the display as readily as an iPad. The share rises on a curve with the
/// finger's speed, as a Mac's own trackpad's does: flat and finer than the picture while the finger aims, so a small
/// target takes less of a correction, then steeper, for crossing the display. The tracking speed the person set moves
/// the fast end more than the slow one (``TrackingSpeed``), as a Mac's does. Pure.
///
/// The numbers are worked out from the rooms the stage has, measured on the simulators: an upright iPhone 17 Pro's
/// stage is 386 pt across, its picture and the pad under it, which is as wide, 386 pt, showing a 14-inch MacBook
/// Pro's display, 1,512 pt across; an upright iPad Air 11-inch's stage, picture and pad are 804 pt across. A device
/// has yet to tune them by feel. With this curve a slow aim moves the pointer three quarters as far on the picture as
/// the finger moved, on the phone and on the iPad alike, one medium swipe across the pad, about 500 pt a second,
/// crosses 92% of the display, and a fast one crosses it twice.
nonisolated enum PointerAcceleration {
  /// The finger's speed, in points a second, under which it aims and the gain is ``least``.
  static let aim: CGFloat = 100
  /// The finger's speed, in points a second, from which it crosses the display and the gain is ``most``.
  static let cross: CGFloat = 1_200
  /// The share of the display a swipe across the room moves the pointer while the finger aims, at the standard
  /// tracking speed: three quarters of the pad's width over the picture's, which it lines up with, so the pointer goes
  /// three quarters as far on the picture as the finger goes on the glass. Trials weigh 0.5, 0.75 and 1, one to one.
  static let least: CGFloat = 0.75
  /// The share of the display a swipe across the room moves the pointer at its fastest, at the standard tracking
  /// speed: twice across.
  static let most: CGFloat = 2

  /// How far the pointer goes for a finger's travel.
  ///
  /// - Parameter finger: The finger's step, with its speed smoothed (``PointerSpeed``).
  /// - Returns: The pointer's travel, in the Mac's points; none in a room with no width.
  static func travel(_ finger: FingerMove) -> CGPoint {
    guard finger.room > 0 else {
      return .zero
    }
    let gain = gain(speed: finger.speed, tracking: finger.tracking) * finger.display.width / finger.room
    return CGPoint(x: finger.travel.x * gain, y: finger.travel.y * gain)
  }

  /// The share of the display a swipe across the room moves the pointer at a finger's speed: ``least`` while it aims,
  /// rising on a curve that is flat at first and steeper as it goes, to ``most``, each moved by the tracking speed.
  ///
  /// - Parameters:
  ///   - speed: The finger's speed, in points a second.
  ///   - tracking: How fast the pointer goes, as the person set it.
  /// - Returns: The share.
  static func gain(speed: CGFloat, tracking: TrackingSpeed = .standard) -> CGFloat {
    let share = min(max((speed - aim) / (cross - aim), 0), 1)
    let slow = least * tracking.slowFactor
    let fast = most * tracking.fastFactor
    return slow + (fast - slow) * share * share
  }
}
