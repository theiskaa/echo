import CoreGraphics

/// One step of a finger moving Trackpad mode's pointer: how far and how fast it went, when, over a display how many of
/// the Mac's points across and down, which its travel is measured in, in a room how wide, and at the tracking speed the
/// person set.
nonisolated struct FingerMove: Equatable {
  /// Its travel since the last step, in points on the glass.
  var travel: CGPoint
  /// Its speed, in points a second, as the pan says it.
  var speed: CGFloat
  /// When, on the touches' clock.
  var time: Duration
  /// The shown display's size in the Mac's points.
  var display: CGSize
  /// How wide the room the finger moves in is, in points on the glass.
  var room: CGFloat
  /// How fast the pointer goes, as the person set it.
  var tracking = TrackingSpeed.standard
}
