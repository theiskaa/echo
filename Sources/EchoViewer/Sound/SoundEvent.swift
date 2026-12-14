import EchoWire

/// What the session's sound hears, in the order it came.
enum SoundEvent: Sendable {
  /// The person asked to hear the Mac, or to stop.
  case pressed(Bool)
  /// The person pressed the speaker: to hear the Mac when nothing is asked, else to stop.
  case toggled
  /// The shared Mac welcomed this viewer again, so it reads the ask.
  case welcomed
  /// The shared Mac's session said its first word without welcoming again: it reads no ask.
  case spoke
  /// The shared Mac's answer.
  case answered(SoundState)
  /// The decoder and output for a setup are ready, or couldn't be made (nil).
  case prepared(request: UInt32, epoch: UInt32?)
  /// The time for the wait with this number ran out.
  case noAnswer(UInt32)
  /// The link's datagrams ended, so nothing more is heard on it.
  case unheard
}
