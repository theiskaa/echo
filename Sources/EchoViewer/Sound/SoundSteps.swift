import EchoWire

/// What the session's sound does after one event: whether it opens the datagram channel, what it tells the shared Mac,
/// whether it prepares to play a setup or plays one, and whether it stops playing.
struct SoundSteps: Sendable, Equatable {
  /// Whether to open the link's datagram channel, then say whether it opened.
  var open = false
  /// A message for the shared Mac.
  var send: ControlMessage?
  /// A setup to make a decoder and output for, under the newest request.
  var prepare: SoundSetup?
  /// The epoch of the setup whose packets play from now.
  var play: UInt32?
  /// Whether whatever plays stops now and what is queued goes.
  var silence = false
}
