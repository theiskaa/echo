import EchoWire

/// What the session's sound owner hears, in the order it happened: the viewer's asks and readies, the lock, a capture
/// that failed, and the session's end.
enum SoundCue: Sendable {
  /// The viewer asked for sound, or for none.
  case wanted(SoundWanted)
  /// The viewer's decoder is ready for a setup.
  case ready(SoundReady)
  /// The screen locked, or unlocked.
  case locked(Bool)
  /// The capture of the setup with this epoch stopped by itself.
  case failed(UInt32)
  /// The session is ending from here.
  case ended
}
