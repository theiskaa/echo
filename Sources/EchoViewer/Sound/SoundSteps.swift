import EchoWire

/// What the session's sound does after one event: what it has the link do, whether it prepares to play a setup, and
/// whether it stops playing.
struct SoundSteps: Sendable, Equatable {
  /// What the link does next, in order behind what it does already.
  var errand: SoundErrand?
  /// A setup to make a decoder and output for, under the newest request.
  var prepare: SoundSetup?
  /// Whether whatever plays stops now and what is queued goes.
  var silence = false
}
