/// What a playout did to keep sound going, in frames at 48 kHz but for the underruns.
struct PlayoutCounts: Sendable, Equatable {
  /// Times it ran dry and waited to start again.
  var underruns = 0
  /// Frames of silence played in a packet's place, missing or not decoded.
  var concealed = 0
  /// Frames of the oldest sound dropped as too much waited.
  var trimmed = 0
  /// Frames played or skipped to follow the other Mac's clock.
  var steered = 0
}
