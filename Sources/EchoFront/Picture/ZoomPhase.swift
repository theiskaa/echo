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

  /// How fast a settle under way moves now, at `time` on the refreshes' clock, its springs solved once; as it starts,
  /// for one no refresh has stepped yet: what a settle sent on from it goes on at.
  ///
  /// - Parameter time: When, in seconds.
  /// - Returns: How fast its scale grows, as a share of itself a second, zero for no settle; and how fast it moves the
  ///   picture besides, across and down, in points a second, nil for no settle.
  package func velocity(at time: Double) -> (speed: CGFloat, drift: CGPoint?) {
    guard case .settling(_, let motion, let began, _) = self else {
      return (.zero, nil)
    }
    let now = motion.velocity(at: began.map { time - $0 } ?? .zero)
    return (now.speed, now.drift)
  }

  /// Steps a settle under way to the refresh shown at `time`, on the refreshes' clock, in seconds: one no refresh has
  /// stepped yet begins at `last`, the refresh before, so its first step shows one refresh of its way, however long the
  /// work as it was asked for took.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows.
  ///   - last: When the refresh before it showed.
  /// - Returns: Where it comes to rest, what zooms it, and where it stands at `time` (``ZoomSettle/step(at:)``); nil
  ///   for no settle.
  package mutating func step(
    at time: Double,
    after last: Double
  ) -> (landed: ZoomLanding, mover: ZoomHint.Mover, now: (scale: CGFloat, offset: CGPoint, rests: Bool))? {
    guard case .settling(let landed, let motion, let began, let mover) = self else {
      return nil
    }
    let start = began ?? last
    self = .settling(landed, motion, began: start, by: mover)
    return (landed, mover, motion.step(at: time - start))
  }

  /// Whether no zoom is under way.
  package var isIdle: Bool {
    if case .idle = self {
      return true
    }
    return false
  }
}
