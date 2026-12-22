/// What the picture knew as a frame went to the session, for the log of how it fared: when its capture came and its
/// encode began, the stream's size, and what the schedule believed of the link then. None of it goes on the wire.
struct FrameNotes: Sendable {
  /// When the capture queue took the capture it was made of, in host time (``Captured/came``).
  var came: UInt64 = 0
  /// When its encode began, in host time.
  var encodeStarted: UInt64 = 0
  /// The stream's size in pixels.
  var width = 0
  var height = 0
  /// The rate the schedule sent at, in bytes a second.
  var rate = 0
  /// The rate it believed the viewer received at, once timed.
  var delivered: Int?
  /// How many times a queue or a full link had cut the rate, a cut had forgotten what the link delivered long before,
  /// and the link had been learned afresh: counts that only grow.
  var cuts = 0
  var forgotten = 0
  var resets = 0
  /// The path's least round trip, and the one a probe usually takes, once measured.
  var roundTrip: UInt64?
  var usualRoundTrip: UInt64?
  /// Bytes sent and not yet acknowledged, this frame's among them.
  var inFlight = 0
  /// New pictures the capture brought, a count that only grows.
  var captures = 0
}
