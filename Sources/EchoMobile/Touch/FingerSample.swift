import CoreGraphics

/// Where one finger was on the glass and when, as its touch reported it: each of a frame's coalesced places counts, at
/// its own time, so a stroke reads the same at 60 and at 120 Hz.
nonisolated struct FingerSample: Equatable {
  /// Where, in points on the glass.
  var point: CGPoint
  /// When, on the touches' clock.
  var time: Duration
}
