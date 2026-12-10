import CoreGraphics

/// What fingers on the stage have under way: which of their gestures acts, by how many are down, the button a hold
/// pressed and the finger's way since, the loupe over a hold, whether the drawn pointer is what a glide moves, and
/// when the last finger landed, so each landing is read once.
nonisolated struct StageFingers {
  /// Which of the fingers' gestures acts, and what it sends.
  var gestures = FingerGestures()
  /// The button a hold pressed, while one does.
  var held: UInt8?
  /// The holding finger's way across the glass.
  var track = FingerTrack()
  /// The magnifier over a hold.
  var loupe = LoupeTrigger()
  /// Whether a glide at 100% moves Trackpad mode's pointer, which a finger moves, rather than the Mac's.
  var cursorGlides = false
  /// When the last finger landed, on the touches' clock.
  var landed: Duration?
}
