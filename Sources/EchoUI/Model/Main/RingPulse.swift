import SwiftUI

/// One ring of the connecting mark at a moment: how wide it has grown and how far it has faded. The rings leave the
/// mark in turn, each widening as it fades, and start again. Pure.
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
  /// - Returns: The ring; before its first start it is at the mark and unseen.
  static func at(_ elapsed: TimeInterval, ring: Int) -> RingPulse {
    let since = elapsed - Motion.ringStagger * Double(ring)
    guard since >= 0 else {
      return RingPulse(scale: MainLayout.ringFrom, opacity: 0)
    }
    let through = since.truncatingRemainder(dividingBy: Motion.ringPulse) / Motion.ringPulse
    let phase = Motion.ringCurve.value(at: through)
    return RingPulse(
      scale: MainLayout.ringFrom + (MainLayout.ringTo - MainLayout.ringFrom) * phase,
      opacity: MainLayout.ringOpacity * (1 - phase)
    )
  }
}
