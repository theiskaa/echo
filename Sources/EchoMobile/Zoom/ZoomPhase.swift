import CoreGraphics

/// The zoom under way on the stage: none; one that fingers or a trackpad move, which the picture follows; or one let
/// go, or asked for, which settles onto where it comes to rest. Pure.
nonisolated enum ZoomPhase {
  /// None: the picture rests as it is laid out.
  case idle
  /// Fingers or a trackpad move it, and the picture follows them.
  case following(StagePinch)
  /// Let go, or asked for, it settles: where it comes to rest, the way there, when that began, on the refreshes'
  /// clock, in seconds, and what zooms it, for the zoom hint.
  case settling(ZoomLanding, ZoomSettle, began: Double, by: ZoomHint.Mover)

  /// Whether no zoom is under way.
  var isIdle: Bool {
    if case .idle = self {
      return true
    }
    return false
  }
}
