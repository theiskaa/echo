import EchoWire

/// What the session's sound does after one event: what it tells the shared Mac, whether it prepares to play a setup,
/// whether it stops playing, and which request waits on the Mac's word.
struct SoundSteps: Sendable, Equatable {
  /// Messages for the shared Mac, in order.
  var send: [ControlMessage] = []
  /// A setup to make a decoder and output for, under the newest request.
  var prepare: SoundSetup?
  /// Whether whatever plays stops now and what is queued goes.
  var silence = false
  /// A request whose answer is waited for a bounded time.
  var waitFor: UInt32?
}
