/// Whether the person hears the shared Mac, as its speaker button shows it. Every session starts off.
public enum SoundStanding: Sendable, Equatable {
  /// Muted: nothing is asked, captured, sent or played.
  case off
  /// Asked, and not yet playing.
  case starting
  /// Playing what the Mac plays.
  case on
  /// The Mac can't send sound, as an older Echo there, or no way here to play it.
  case unavailable
  /// The Mac won't let this device hear it now, as while its screen is locked.
  case denied
  /// The link's way for sound ended: only connecting again can carry it.
  case lost
}
