import CoreGraphics

/// How fast Trackpad mode's pointer goes, as the person set it in Settings › Touch: five steps, the middle the
/// standard. As on a Mac, the steps part most at the fast end: each goes a quarter farther than the one before it on a
/// fast swipe, and only a little farther on a slow aim, so a faster setting crosses the display sooner and still aims
/// finely. Pure.
nonisolated enum TrackingSpeed: Int, CaseIterable, Sendable {
  case slowest, slower, standard, faster, fastest

  // How much farther each step goes than the one before it on a fast swipe.
  private static let fastStep: CGFloat = 1.25
  // How much farther each step goes than the one before it on a slow aim: a tenth. Trials weigh 1, 1.1 and 1.25.
  private static let slowStep: CGFloat = 1.1

  /// The speed at a step of Settings' slider, the nearest one for a step it doesn't have.
  ///
  /// - Parameter step: The step, from the slowest.
  init(step: Int) {
    let steps = Self.allCases
    self = steps[min(max(step, .zero), steps.count - 1)]
  }

  /// How far the pointer goes at this speed on a slow aim, for what it goes at the standard one.
  var slowFactor: CGFloat {
    pow(Self.slowStep, fromStandard)
  }

  /// How far the pointer goes at this speed on a fast swipe, for what it goes at the standard one.
  var fastFactor: CGFloat {
    pow(Self.fastStep, fromStandard)
  }

  // How many steps above the standard it is; below it, fewer than none.
  private var fromStandard: CGFloat {
    CGFloat(rawValue - Self.standard.rawValue)
  }
}
