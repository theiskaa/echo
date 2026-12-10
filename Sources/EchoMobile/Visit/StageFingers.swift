import CoreGraphics

/// What fingers on the stage have under way between their gestures' calls: the button a hold holds and where its finger
/// last was, whether Trackpad mode's finger drags, which a tap armed, and whether its pointer glides the picture, how
/// far two fingers have moved, whether they scroll or began at the right edge, whether a third finger ended their
/// scroll, the rule that tells their pinch from their scroll, and when the loupe shows.
nonisolated struct StageFingers {
  /// The button a hold holds down, while one does.
  var held: UInt8?
  /// Where the holding finger last was on the stage, and when, for its travel and speed.
  var holdAt: (point: CGPoint, time: Duration)?
  /// Whether Trackpad mode's finger landed soon after a tap's lift, so its move drags.
  var armed = false
  /// Whether Trackpad mode's finger drags now, its button down.
  var dragging = false
  /// Whether the drawn pointer, which a finger moves, rests where the picture glides at 100%.
  var cursorGlides = false
  /// How far two fingers' middle has moved since their pan began, in the stage's points.
  var pairTravel = CGPoint.zero
  /// Whether two fingers scroll the Mac now.
  var scrolling = false
  /// Whether a third finger ended their scroll, so nothing more of it goes.
  var scrollEnded = false
  /// Whether two fingers began near the picture's right edge: Notification Center's swipe, which scrolls nothing.
  var rightEdge = false
  /// Whether two fingers pinch or scroll, decided once while they stay down.
  var pair = TwoFingerRule()
  /// When the system's magnifier shows over a hold.
  var loupe = LoupeTrigger()
}
