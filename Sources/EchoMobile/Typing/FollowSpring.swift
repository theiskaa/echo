import CoreGraphics
import Foundation

/// A move of the view no finger drives, as keeping the caret in sight: a spring with no bounce, ``Motion/follow``
/// long, carrying what shows to its target; a new target while it moves redirects it from its own speed, so typing
/// fast never stutters. Pure.
nonisolated struct FollowSpring: Equatable {
  /// Where it is.
  private(set) var position: CGPoint
  /// How fast it moves, in points a second.
  private(set) var velocity = CGPoint.zero
  /// Where it goes.
  private(set) var target: CGPoint
  // Its pace, 2π over its response, a second.
  private let pace: CGFloat

  // How near its target, in points, and how slow, in points a second, it counts as at rest.
  private static let near: CGFloat = 0.25
  private static let slow: CGFloat = 4

  /// A spring at rest at `position`, going to `target`.
  ///
  /// - Parameters:
  ///   - position: Where it starts.
  ///   - target: Where it goes.
  ///   - response: How long it takes, in seconds.
  init(from position: CGPoint, to target: CGPoint, response: CGFloat) {
    self.position = position
    self.target = target
    pace = response > 0 ? 2 * .pi / response : .infinity
  }

  /// Sends it to a new target from where it is, at the speed it has.
  ///
  /// - Parameter target: The target.
  mutating func aim(at target: CGPoint) {
    self.target = target
  }

  /// Steps it on by `elapsed` seconds, as a spring with no bounce does.
  ///
  /// - Parameter elapsed: The time, in seconds.
  /// - Returns: Whether it came to rest at its target.
  mutating func step(by elapsed: CGFloat) -> Bool {
    guard pace.isFinite else {
      position = target
      velocity = .zero
      return true
    }
    guard elapsed > 0 else {
      return false
    }
    let across = Self.step(position.x - target.x, velocity.x, pace, elapsed)
    let down = Self.step(position.y - target.y, velocity.y, pace, elapsed)
    position = CGPoint(x: target.x + across.offset, y: target.y + down.offset)
    velocity = CGPoint(x: across.speed, y: down.speed)
    let rests =
      hypot(position.x - target.x, position.y - target.y) < Self.near && hypot(velocity.x, velocity.y) < Self.slow
    if rests {
      position = target
      velocity = .zero
    }
    return rests
  }

  // One way of a critically damped spring: `(A + B·t)·e^(−ωt)` from its target, with `A` where it is and `B` its speed
  // plus ω times `A`.
  private static func step(
    _ offset: CGFloat,
    _ speed: CGFloat,
    _ pace: CGFloat,
    _ elapsed: CGFloat
  ) -> (offset: CGFloat, speed: CGFloat) {
    let lead = speed + pace * offset
    let decay = exp(-pace * elapsed)
    let next = (offset + lead * elapsed) * decay
    return (next, (lead - pace * (offset + lead * elapsed)) * decay)
  }
}
