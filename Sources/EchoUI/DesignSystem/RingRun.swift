import SwiftUI

/// How the rings that leave Echo's mark run: how wide they grow, how strong they get, and how they follow each other.
struct RingRun: Equatable, Sendable {
  /// How large a ring is as it starts and as it goes, of its own size.
  let from: Double
  let to: Double
  /// How much of a ring shows at its strongest.
  let opacity: Double
  /// How far through its time a ring is at its strongest, having faded in until then; 0 where it starts at that.
  let rise: Double
  /// How long a ring takes, in seconds, and how long after the one before it starts.
  let lasts: Double
  let stagger: Double
  /// How a ring grows, and how it fades.
  let curve: UnitCurve

  /// The connecting mark's: close round it and quick.
  static let connecting = RingRun(
    from: MainLayout.ringFrom,
    to: MainLayout.ringTo,
    opacity: MainLayout.ringOpacity,
    rise: 0,
    lasts: Motion.ringPulse,
    stagger: Motion.ringStagger,
    curve: Motion.ringCurve
  )
  /// The introduction's, on a page of its own: wide, slow and faint, coming out from under the mark.
  static let introduction = RingRun(
    from: IntroductionLayout.ringFrom,
    to: IntroductionLayout.ringTo,
    opacity: IntroductionLayout.ringOpacity,
    rise: IntroductionLayout.ringRise,
    lasts: Motion.introductionRing,
    stagger: Motion.introductionRingStagger,
    curve: Motion.introductionRingCurve
  )
}
