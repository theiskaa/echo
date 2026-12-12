import CoreGraphics

/// How far Trackpad mode's pointer goes for a finger's travel. A swipe across the room the finger moves in, the pad
/// where one shows and the whole stage where none does, crosses a share of the Mac's display, whatever the room's size,
/// the picture's or its zoom, so a phone crosses the display as readily as an iPad. The share rises on a curve with the
/// finger's speed, as a Mac's own trackpad's does: flat while the finger aims, then steeper, for crossing the display.
/// Pure.
///
/// The numbers are worked out from the rooms the stage has, measured on the simulators: an upright iPhone 17 Pro's
/// stage is 386 pt across, its pad 362 pt, showing a 14-inch MacBook Pro's display, 1,512 pt across, in 386 pt at Fit;
/// an upright iPad Air 11-inch's stage is 804 pt across, its pad 780 pt, the picture 804 pt. A device has yet to tune
/// them by feel. With this curve a slow aim moves the pointer as far on the picture as the finger moved, 1.00 of it on
/// the phone and 0.97 on the iPad, and one medium swipe across the pad, about 500 pt a second, crosses 108% of the
/// display. Aiming one to one leaves no room for a medium swipe to cross less than the display: its gain can't fall
/// under the aim's.
nonisolated enum PointerAcceleration {
  /// The finger's speed, in points a second, under which it aims and the gain is ``least``.
  static let aim: CGFloat = 100
  /// The finger's speed, in points a second, from which it crosses the display and the gain is ``most``.
  static let cross: CGFloat = 1_200
  /// The share of the display a swipe across the room moves the pointer while the finger aims: on the phone's pad, the
  /// pad's width over the picture's, so the pointer goes as far on the picture as the finger goes on the glass.
  static let least: CGFloat = 0.94
  /// The share of the display a swipe across the room moves the pointer at its fastest: twice across.
  static let most: CGFloat = 2

  /// How far the pointer goes for a finger's travel.
  ///
  /// - Parameter finger: The finger's step, with its speed smoothed (``PointerSpeed``).
  /// - Returns: The pointer's travel, in the Mac's points; none in a room with no width.
  static func travel(_ finger: FingerMove) -> CGPoint {
    guard finger.room > 0 else {
      return .zero
    }
    let gain = gain(speed: finger.speed) * finger.tracking.factor * finger.display.width / finger.room
    return CGPoint(x: finger.travel.x * gain, y: finger.travel.y * gain)
  }

  /// The share of the display a swipe across the room moves the pointer at a finger's speed, at the standard tracking
  /// speed: ``least`` while it aims, rising on a curve that is flat at first and steeper as it goes, to ``most``.
  ///
  /// - Parameter speed: The finger's speed, in points a second.
  /// - Returns: The share.
  static func gain(speed: CGFloat) -> CGFloat {
    let share = min(max((speed - aim) / (cross - aim), 0), 1)
    return least + (most - least) * share * share
  }
}
