import CoreGraphics

/// A finger's way across the glass while a hold's drag follows it: how far it went since the last place and how fast,
/// and where it was last. Pure.
nonisolated struct FingerTrack {
  /// Where the finger was last, in the stage's points; nil before it lands and after it lifts.
  private(set) var last: CGPoint?
  private var at: Duration?

  /// The finger is here now, as the hold presses.
  ///
  /// - Parameters:
  ///   - point: Where, in the stage's points.
  ///   - time: When.
  mutating func began(at point: CGPoint, time: Duration) {
    last = point
    at = time
  }

  /// The finger moved here.
  ///
  /// - Parameters:
  ///   - point: Where, in the stage's points.
  ///   - time: When.
  /// - Returns: Its travel since the last place, in points, and its speed, in points a second; none before it landed.
  mutating func moved(to point: CGPoint, at time: Duration) -> (travel: CGPoint, speed: CGFloat) {
    defer {
      last = point
      at = time
    }
    guard let last, let at else {
      return (.zero, .zero)
    }
    let travel = CGPoint(x: point.x - last.x, y: point.y - last.y)
    let seconds = (time - at) / .seconds(1)
    return (travel, seconds > 0 ? hypot(travel.x, travel.y) / seconds : .zero)
  }

  /// The finger lifted.
  mutating func ended() {
    last = nil
    at = nil
  }
}
