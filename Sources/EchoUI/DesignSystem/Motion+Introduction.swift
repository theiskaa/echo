import SwiftUI

/// The introduction's pages, going from one to the next.
extension Motion {
  /// The move from a page to the next, and the mark's to its next place: a spring with no bounce.
  static let introductionMove = Animation.spring(duration: 0.42, bounce: 0)
  /// What fades with it, and every change within a page.
  static let introductionFade = strong(0.22)
  /// How far a page's parts slide.
  static let introductionSlide: CGFloat = Platform.pick(mac: 28, mobile: 44)
  /// How far what comes into a page rises.
  static let introductionRiseBy: CGFloat = 18
  /// How long after the title the line under it moves, and everything else.
  static let introductionLine = 0.03
  static let introductionRest = 0.06
  /// How long one of the mark's rings takes, and how long after the one before it starts, in seconds.
  static let introductionRing = 2.7
  static let introductionRingStagger = 0.9
  /// How the rings grow and fade.
  static let introductionRingCurve = UnitCurve.bezier(
    startControlPoint: UnitPoint(x: 0.2, y: 0.6),
    endControlPoint: UnitPoint(x: 0.35, y: 1)
  )

  /// Something that comes into a page whose words stay, as a Mac found: it rises into its place as it fades in, and
  /// only fades as it goes.
  ///
  /// - Parameter still: Whether the person asked for less motion: it only fades.
  /// - Returns: The transition.
  @MainActor static func introductionRise(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(still ? reduced : introductionFade)
        .combined(with: OffsetTransition(CGSize(width: 0, height: still ? 0 : introductionRiseBy)))
        .animation(still ? reduced : introductionMove),
      removal: OpacityTransition()
        .animation(still ? reduced : introductionFade)
    )
  }
}
