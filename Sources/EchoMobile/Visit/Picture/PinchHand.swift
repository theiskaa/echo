import CoreGraphics

/// The fingers of a pinch, or a trackpad's, while they move the zoom: where they landed, what they last asked for, and
/// what the picture has still to catch up of what they did before the pinch was let through. Pure.
nonisolated struct PinchHand {
  /// Where they landed on the stage, which a pinch given back goes back about.
  let landed: CGPoint
  /// How far they have spread since, as a share of their first distance, as they last asked for.
  private(set) var spread: CGFloat = 1
  /// Where their middle was last, on the stage.
  private(set) var at: CGPoint
  /// How fast they last spread, in log a second.
  private(set) var speed: CGFloat = .zero
  /// What of what they did is still to show, more of it at each refresh; nil once it all does.
  private(set) var left: PinchCatchUp?
  /// Whether letting go now leaves full screen, as they last felt it, either way (``PinchOut``).
  var feltOut = false

  /// Fingers that landed here, before they asked for anything.
  ///
  /// - Parameters:
  ///   - landed: Where, on the stage.
  ///   - left: What they did before their pinch was let through; nil to show it at once.
  init(landed: CGPoint, left: PinchCatchUp?) {
    self.landed = landed
    at = landed
    self.left = left
  }

  /// They ask for more, or a refresh shows more of what they asked for.
  ///
  /// - Parameters:
  ///   - spread: How far they have spread since they landed, as a share of their first distance.
  ///   - point: Where their middle is, on the stage.
  ///   - speed: How fast they spread, in log a second.
  ///   - now: When, in seconds on the refreshes' clock.
  /// - Returns: The spread and the middle to show now: theirs, less what is still to catch up.
  mutating func ask(
    _ spread: CGFloat,
    at point: CGPoint,
    speed: CGFloat,
    now: Double
  ) -> (spread: CGFloat, at: CGPoint) {
    self.spread = spread
    at = point
    self.speed = speed
    guard let left, !left.done(at: now) else {
      left = nil
      return (spread, point)
    }
    let held = left.held(at: now)
    return (spread / held.spread, CGPoint(x: point.x - held.travel.x, y: point.y - held.travel.y))
  }
}
