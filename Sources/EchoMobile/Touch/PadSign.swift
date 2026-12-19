import CoreGraphics

/// What the stage shows of a finger's stroke on Trackpad mode's pad, as the input carried it out.
nonisolated enum PadSign: Equatable {
  /// The drawn pointer is here now, in the picture's own points.
  case pointer(CGPoint)
  /// The pointer goes under the finger, on the picture over the pad in an upright roomy room.
  case place
  /// A tap clicked at the pointer, in the pad's corner or not.
  case clicked(CGPoint, corner: Bool)
  /// The button went down at the pointer.
  case pressed(CGPoint)
  /// The button came up.
  case released
  /// The stroke's motion ended.
  case ended
  /// The fingers hold off until every one lifts, as another let go of what the pad held.
  case holdOff
}
