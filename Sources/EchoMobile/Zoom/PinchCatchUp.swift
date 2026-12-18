import CoreGraphics

/// What a pinch let through after its fingers moved has still to catch up of what they did since they landed: how far
/// they spread, as a share of their first distance, and how far their middle travelled. Shown at once it would jump,
/// so the picture starts from where it stands and gains it over a short time matched to the fingers' own speed, the
/// time their spread takes to go as far again, held between a shortest and a longest; it eases in and out over that
/// time, so its speed never jumps. Pure.
nonisolated struct PinchCatchUp {
  // The spread held back as it starts, in log, and the travel, in points.
  private let spread: CGFloat
  private let travel: CGPoint
  // Under a fifth of a percent of spread, a point on an iPad's picture a few hundred points across, and a quarter point
  // of travel, nothing is held back.
  private static let leastSpread: CGFloat = 0.002
  private static let leastTravel: CGFloat = 0.25
  // The ease in and out a catch-up gains by, 3t² − 2t³, whose speed is none at either end.
  private static let easeRise: CGFloat = 3
  private static let easeFall: CGFloat = 2
  // When it starts and how long it takes, in seconds on the refreshes' clock.
  private let start: Double
  private let length: Double

  /// What a pinch let through now has still to catch up; nil where it is too little to show.
  ///
  /// - Parameters:
  ///   - spread: How far the fingers spread since they landed, as a share of their first distance.
  ///   - travel: How far their middle travelled since they landed, in points.
  ///   - speed: How fast they spread now, in log a second.
  ///   - time: When it is let through, in seconds on the refreshes' clock.
  ///   - lengths: The shortest and longest time it takes, in seconds.
  init?(spread: CGFloat, travel: CGPoint, speed: CGFloat, at time: Double, lengths: ClosedRange<Double>) {
    let logSpread = spread > 0 ? log(spread) : .zero
    guard abs(logSpread) >= Self.leastSpread || hypot(travel.x, travel.y) >= Self.leastTravel else {
      return nil
    }
    self.spread = logSpread
    self.travel = travel
    start = time
    let matched = abs(speed) > 0 ? Double(abs(self.spread) / abs(speed)) : lengths.upperBound
    length = min(max(matched, lengths.lowerBound), lengths.upperBound)
  }

  /// What is still held back at `time`: the share of the spread to divide by, and the travel to take off.
  ///
  /// - Parameter time: When, in seconds on the refreshes' clock.
  /// - Returns: What is held back.
  func held(at time: Double) -> (spread: CGFloat, travel: CGPoint) {
    let left = self.left(at: time)
    return (exp(spread * left), CGPoint(x: travel.x * left, y: travel.y * left))
  }

  /// Whether it has all caught up by `time`.
  ///
  /// - Parameter time: When, in seconds on the refreshes' clock.
  /// - Returns: Whether it has.
  func done(at time: Double) -> Bool {
    left(at: time) == .zero
  }

  // The share still held back: all of it as it starts and none once its time is up, easing out of the one and into
  // the other, so the speed it adds starts and ends at none.
  private func left(at time: Double) -> CGFloat {
    guard length > 0 else {
      return .zero
    }
    let along = CGFloat(min(max((time - start) / length, .zero), 1))
    return 1 - along * along * (Self.easeRise - Self.easeFall * along)
  }
}
