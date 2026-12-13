import CoreGraphics

/// How a finger on Trackpad mode's pad moves the pointer: over a picture of what size, showing a display of how many
/// of the Mac's points, from a pad how wide, at the tracking speed the person set.
nonisolated struct PadTravel: Equatable {
  /// The picture's size, in its own points.
  var picture: CGSize
  /// The shown display's size, in the Mac's points.
  var display: CGSize
  /// How wide the pad is, in points on the glass.
  var width: CGFloat
  /// How fast the pointer goes.
  var tracking = TrackingSpeed.standard

  /// A finger's motion as a step of the pointer in this room.
  ///
  /// - Parameter motion: How the finger moved.
  /// - Returns: The step.
  func step(_ motion: OneFinger.Motion) -> FingerMove {
    FingerMove(
      travel: motion.travel,
      speed: motion.speed,
      time: motion.time,
      display: display,
      room: width,
      tracking: tracking
    )
  }
}
