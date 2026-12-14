import EchoWire

/// What the session's sound owner hears, in the order it happened: the viewer's asks and readies, and the lock.
enum SoundCue: Sendable {
  /// The viewer asked for sound, or for none.
  case wanted(SoundWanted)
  /// The viewer's decoder is ready for a setup.
  case ready(SoundReady)
  /// The screen locked, or unlocked.
  case locked(Bool)
}
