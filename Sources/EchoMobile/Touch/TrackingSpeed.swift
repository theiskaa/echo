import CoreGraphics

/// How fast Trackpad mode's pointer goes, as the person set it in Settings › Touch: five steps, the middle the
/// standard, each going a quarter farther than the one before it. Pure.
nonisolated enum TrackingSpeed: Int, CaseIterable, Sendable {
  case slowest, slower, standard, faster, fastest

  // How much farther each step goes than the one before it.
  private static let stepFactor: CGFloat = 1.25

  /// The speed at a step of Settings' slider, the nearest one for a step it doesn't have.
  ///
  /// - Parameter step: The step, from the slowest.
  init(step: Int) {
    let steps = Self.allCases
    self = steps[min(max(step, .zero), steps.count - 1)]
  }

  /// How far the pointer goes at this speed for what it goes at the standard one.
  var factor: CGFloat {
    pow(Self.stepFactor, CGFloat(rawValue - Self.standard.rawValue))
  }
}
