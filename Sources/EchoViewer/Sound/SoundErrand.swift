import EchoWire

/// What the session's sound has the link do, in order, apart from the events it takes in, so no wait on the link holds
/// up a mute.
enum SoundErrand: Sendable {
  /// Opens the datagram channel, then says whether it opened.
  case openChannel
  /// Says a message to the shared Mac.
  case say(ControlMessage)
}
