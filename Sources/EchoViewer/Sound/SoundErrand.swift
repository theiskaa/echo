import EchoWire

/// What the session's sound has the link do, in order, apart from the events it takes in, so no wait on the link holds
/// up a mute.
enum SoundErrand: Sendable, Equatable {
  /// Opens the datagram channel, then says whether it opened.
  case openChannel
  /// Says a message to the shared Mac.
  case say(ControlMessage)
  /// Says a setup is ready, then plays what arrives for it, only if it is still the setup prepared when its turn
  /// comes: a mute or a wait that ran out meanwhile silenced it, and the Mac never hears it was ready.
  case ready(ControlMessage, epoch: UInt32)
}
