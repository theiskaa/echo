import SwiftUI

extension IntroductionLayout {
  /// The box the Mac's pages stand in, in the middle of their window: a larger window only grows the ground round it.
  static let box = CGSize(width: 860, height: 608)
  /// Its measures.
  static let mac = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 190, scale: 1.16),
    small: IntroductionMeasures.Mark(middle: 50, scale: 0.4),
    looking: IntroductionMeasures.Mark(middle: 262, scale: 0.96),
    waiting: IntroductionMeasures.Mark(middle: 262, scale: 0.96),
    ring: 36,
    welcomeTitle: 280,
    welcomeLine: 11,
    title: 82,
    line: 7,
    lifted: 40,
    middle: 28,
    finding: 394,
    side: 100,
    foot: 10,
    back: 0
  )
  /// From the sides of a window under ``wideFrom``.
  static let macNarrowSide: CGFloat = 32
  /// From the foot of a window lower than the box to a main button with none under it.
  static let macLowFoot: CGFloat = 20
  /// The two halves of a page's middle beside each other: as tall as this, and more where their words need it.
  static let macHalfHeight: CGFloat = 280
  /// The welcome's line at its widest.
  static let macWelcomeWords: CGFloat = 420
}
