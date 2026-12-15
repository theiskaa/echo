import CoreGraphics
import Foundation

/// A move of the view no finger drives, as keeping the caret in sight: a spring with no bounce
/// (``CriticalSpring``), ``Motion/follow`` long, carrying what shows to its target; a new target while it moves
/// redirects it from its own speed, so typing fast never stutters. Pure.
package struct FollowSpring: Equatable {
  /// Where it is.
  package private(set) var position: CGPoint
  /// How fast it moves, in points a second.
  package private(set) var velocity = CGPoint.zero
  /// Where it goes.
  package private(set) var target: CGPoint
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
  package init(from position: CGPoint, to target: CGPoint, response: CGFloat) {
    self.position = position
    self.target = target
    pace = CriticalSpring.pace(response: response)
  }

  /// Sends it to a new target from where it is, at the speed it has.
  ///
  /// - Parameter target: The target.
  package mutating func aim(at target: CGPoint) {
    self.target = target
  }

  /// Steps it on by `elapsed` seconds, as a spring with no bounce does.
  ///
  /// - Parameter elapsed: The time, in seconds.
  /// - Returns: Whether it came to rest at its target.
  package mutating func step(by elapsed: CGFloat) -> Bool {
    guard pace.isFinite else {
      position = target
      velocity = .zero
      return true
    }
    guard elapsed > 0 else {
      return false
    }
    let across = CriticalSpring.step(position.x - target.x, speed: velocity.x, pace: pace, by: elapsed)
    let down = CriticalSpring.step(position.y - target.y, speed: velocity.y, pace: pace, by: elapsed)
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
}
