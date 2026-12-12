import CoreGraphics

/// What fingers on the stage have under way: which of their gestures acts, by how many are down, the button a hold
/// pressed and the finger's way since, whether the drawn pointer is what a glide moves, and the readings of the pans
/// that move the pointer and scroll.
nonisolated struct StageFingers {
  /// Which of the fingers' gestures acts, and what it sends.
  var gestures = FingerGestures()
  /// The button a hold pressed, while one does.
  var held: UInt8?
  /// The holding finger's way across the glass.
  var track = FingerTrack()
  /// Whether a glide at 100% moves Trackpad mode's pointer, which a finger moves, rather than the Mac's.
  var pointerGlides = false
  /// Trackpad mode's one finger's pan's readings so far.
  var pointerTravel = PanTravel()
  /// Two fingers' pan's readings so far.
  var twoTravel = PanTravel()
}
