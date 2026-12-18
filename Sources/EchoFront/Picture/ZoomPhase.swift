import CoreGraphics

/// The zoom under way on the stage: none; one that fingers or a trackpad move, which the picture follows; or one let
/// go, or asked for, which settles onto where it comes to rest. Pure.
package enum ZoomPhase {
  /// None: the picture rests as it is laid out.
  case idle
  /// Fingers or a trackpad move it, and the picture follows them.
  case following(PicturePinch)
  /// Let go, or asked for, it settles: where it comes to rest, the way there, when that began, on the refreshes'
  /// clock, in seconds, and what zooms it, for the zoom hint. It begins at the first refresh that steps it, so the
  /// work done as it is asked for never eats into its way; nil till then.
  case settling(ZoomLanding, ZoomSettle, began: Double?, by: ZoomHint.Mover)

  /// How fast a settle under way grows now, as a share of itself a second, at `time` on the refreshes' clock; as it
  /// starts, for one no refresh has stepped yet. Zero for no settle.
  ///
  /// - Parameter time: When, in seconds.
  /// - Returns: The speed.
  package func speed(at time: Double) -> CGFloat {
    guard case .settling(_, let motion, let began, _) = self else {
      return .zero
    }
    return motion.speed(at: began.map { time - $0 } ?? .zero)
  }

  /// How fast a settle under way moves the picture now besides its scale, in points a second, at `time` on the
  /// refreshes' clock; as it starts, for one no refresh has stepped yet. Nil for no settle.
  ///
  /// - Parameter time: When, in seconds.
  /// - Returns: The speed, across and down.
  package func drift(at time: Double) -> CGPoint? {
    guard case .settling(_, let motion, let began, _) = self else {
      return nil
    }
    return motion.drift(at: began.map { time - $0 } ?? .zero)
  }

  /// Whether no zoom is under way.
  package var isIdle: Bool {
    if case .idle = self {
      return true
    }
    return false
  }
}
