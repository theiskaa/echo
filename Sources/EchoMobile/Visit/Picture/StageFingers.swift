import CoreGraphics

/// What fingers on the stage have under way: which of their gestures acts, by how many are down, the button a hold
/// pressed and the finger's way since, Touch mode's hold, what one finger's stroke does and which finger leads it on
/// the pad, whether the drawn pointer is what a glide moves, the readings of the pans that slide and scroll, whether a
/// slide while watching was answered, and where two fingers landed.
nonisolated struct StageFingers {
  /// Which of the fingers' gestures acts, and what it sends.
  var gestures = FingerGestures()
  /// The button a hold pressed, while one does.
  var held: UInt8?
  /// The holding finger's way across the glass.
  var track = FingerTrack()
  /// Touch mode's hold of one finger: a right click while it rests, a drag once it moves.
  var touchHold = TouchHold()
  /// What one finger's stroke under way does, or its hold or tap, as decided when it landed.
  var landing = LandedStroke()
  /// Whether a glide at 100% moves Trackpad mode's pointer, which a finger moves, rather than the Mac's.
  var pointerGlides = false
  /// The finger whose stroke on Trackpad mode's pad is under way, by its touch, and where it was last on the stage.
  var lead: ObjectIdentifier?
  var leadPoint = CGPoint.zero
  /// Touch mode's one finger's slide's readings so far.
  var slideTravel = PanTravel()
  /// Whether the slide of one finger bounced Control as it lifted, until the next finger lands.
  var slideAnswered = false
  /// Whether a finger landed at a side of full screen and may still swipe at it, so it hasn't touched the Mac yet.
  var maySwipeSide = false
  /// Two fingers' pan's readings so far.
  var twoTravel = PanTravel()
  /// Where the two fingers down landed on the picture, their middle in the picture's own points; nil off it.
  var pairLanded: CGPoint?
}
