import EchoWire

/// What the session's sound hears, in the order it came.
enum SoundEvent: Sendable {
  /// The person asked to hear the Mac, the output as it stood when they pressed: what the speaker they pressed
  /// offered, never a toggle, so a press on a speaker drawn for an earlier link can only stop.
  case pressedOn(OutputMark)
  /// The person asked to stop.
  case pressedOff
  /// The speaker of this setup went on to a new output, as the default output moved while the one before stayed:
  /// the press plays on it from now.
  case outputMoved(epoch: UInt32, to: OutputMark)
  /// The shared Mac welcomed this viewer again, so it reads the ask.
  case welcomed
  /// The shared Mac's session said its first word without welcoming again: it reads no ask.
  case spoke
  /// The link's datagram channel opened, or can't.
  case opened(Bool)
  /// The shared Mac's answer.
  case answered(SoundState)
  /// The decoder and output for a setup are ready, or couldn't be made.
  case prepared(request: UInt32, epoch: UInt32, ready: Bool)
  /// The output of a setup changed under it, which stopped it.
  case outputEnded(epoch: UInt32)
  /// The time for the wait with this number ran out.
  case noAnswer(UInt32)
  /// The link's datagrams ended, so nothing more is heard on it.
  case unheard
  /// The profile to ask for may have changed, as the network did: what is asked or heard is asked again in it.
  case rerouted
}
