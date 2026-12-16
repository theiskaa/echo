/// Where a session's input stands in its life, which says what of it may go: each use the viewer makes of this Mac,
/// as ``InputUse`` names them, goes only in the phases ``InputUse/goes(in:)`` says, and then only while the viewer may
/// control this Mac, and, for most, while the screen is unlocked.
enum InputPhase: Sendable, Equatable {
  /// The session it replaced still lets go of what it held: nothing is posted yet, though files the link cut, and
  /// drops queued on the viewer, go on.
  case waiting
  /// Everything goes.
  case open
  /// Handed over, or its tasks are ending: a transfer under way goes on, to be cut and taken up by the next session,
  /// and nothing new begins.
  case closed
  /// Ended from here: nothing goes at all.
  case withdrawn
}
