import SwiftUI

/// One ring leaving Echo's mark at a moment: how wide it has grown and how far it has faded. The rings leave the mark
/// in turn, each widening as it fades, and start again. Pure.
struct RingPulse: Equatable {
  /// The ring's size, of the mark's.
  let scale: Double
  /// How much of the ring shows.
  let opacity: Double

  /// The ring at a moment.
  ///
  /// - Parameters:
  ///   - elapsed: The seconds since the rings began.
  ///   - ring: Which ring, from zero: each starts a stagger after the one before.
  ///   - run: How the rings run: as the connecting mark's do, unless another is given.
  /// - Returns: The ring; before its first start it is at the mark and unseen.
  static func at(_ elapsed: TimeInterval, ring: Int, of run: RingRun = .connecting) -> RingPulse {
    let since = elapsed - run.stagger * Double(ring)
    guard since >= 0 else {
      return RingPulse(scale: run.from, opacity: 0)
    }
    let through = since.truncatingRemainder(dividingBy: run.lasts) / run.lasts
    return RingPulse(
      scale: run.from + (run.to - run.from) * run.curve.value(at: through),
      opacity: run.opacity * strength(at: through, of: run)
    )
  }

  // How strong a ring is this far through its time: up to its strongest, then down to nothing, each on the curve.
  private static func strength(at through: Double, of run: RingRun) -> Double {
    guard through >= run.rise else {
      return run.curve.value(at: through / run.rise)
    }
    return 1 - run.curve.value(at: (through - run.rise) / (1 - run.rise))
  }
}
