import CoreGraphics
import Foundation

/// A move of the view no finger drives, as keeping the caret in sight: a spring with no bounce (``CriticalSpring``),
/// ``Motion/follow`` long, carrying what shows to its target. A new target while it moves redirects it from its own
/// speed; one onward that comes within a response of the last, as each place a caret typed along a line asks for, is
/// glided to at an even pace over as long as the last took to come, rather than jumped to, so a stream of targets is
/// followed at the speed they come at, steadily, never surging at each and slowing between. Pure.
package struct FollowSpring: Equatable {
  /// Where it is.
  package private(set) var position: CGPoint
  /// How fast it moves, in points a second.
  package private(set) var velocity = CGPoint.zero
  /// Where it goes.
  package private(set) var target: CGPoint
  // Its pace, 2π over its response, a second.
  private let pace: CGFloat
  // Its response, in seconds: the most time between two targets that are glided between.
  private let response: CGFloat
  // How long since it was last aimed, in seconds.
  private var since: CGFloat = .zero
  // Where it goes now on the way to its target, while it glides there.
  private var glide: Glide?

  // How near its target, in points, and how slow, in points a second, it counts as at rest.
  private static let near: CGFloat = 0.25
  private static let slow: CGFloat = 4

  // A glide of where it goes, from where it went as it was aimed again, on to its target at an even pace.
  private struct Glide: Equatable {
    // Where it starts.
    var from: CGPoint
    // How long it takes, in seconds.
    var length: CGFloat
    // How long it has run, in seconds.
    var run: CGFloat = .zero
  }

  /// A spring at rest at `position`, going to `target`.
  ///
  /// - Parameters:
  ///   - position: Where it starts.
  ///   - target: Where it goes.
  ///   - response: How long it takes, in seconds.
  package init(from position: CGPoint, to target: CGPoint, response: CGFloat) {
    self.position = position
    self.target = target
    self.response = response
    pace = CriticalSpring.pace(response: response)
  }

  /// Sends it to a new target from where it is, at the speed it has: glided to over as long as the last target took
  /// to come, where that is within its response and the target lies on the way it moves; else at once, so one behind
  /// it turns it back without delay.
  ///
  /// - Parameter target: The target.
  package mutating func aim(at target: CGPoint) {
    let from = goal
    let gap = since
    let onward = (target.x - from.x) * velocity.x >= .zero && (target.y - from.y) * velocity.y >= .zero
    self.target = target
    since = .zero
    glide = onward && gap > .zero && gap < response ? Glide(from: from, length: gap) : nil
  }

  /// Steps it on by `elapsed` seconds, as a spring with no bounce does, following its glide while it glides.
  ///
  /// - Parameter elapsed: The time, in seconds.
  /// - Returns: Whether it came to rest at its target.
  package mutating func step(by elapsed: CGFloat) -> Bool {
    guard pace.isFinite else {
      position = target
      velocity = .zero
      glide = nil
      return true
    }
    guard elapsed > 0 else {
      return false
    }
    since += elapsed
    var left = elapsed
    if var glide {
      let part = min(left, glide.length - glide.run)
      let speed = CGVector(
        dx: (target.x - glide.from.x) / glide.length,
        dy: (target.y - glide.from.y) / glide.length
      )
      let from = goal
      let across = Self.follow(position.x - from.x, speed: velocity.x, goal: speed.dx, pace: pace, by: part)
      let down = Self.follow(position.y - from.y, speed: velocity.y, goal: speed.dy, pace: pace, by: part)
      glide.run += part
      left -= part
      self.glide = glide.run < glide.length ? glide : nil
      let to = goal
      position = CGPoint(x: to.x + across.offset, y: to.y + down.offset)
      velocity = CGPoint(x: across.speed, y: down.speed)
    }
    if left > 0 {
      let across = CriticalSpring.step(position.x - target.x, speed: velocity.x, pace: pace, by: left)
      let down = CriticalSpring.step(position.y - target.y, speed: velocity.y, pace: pace, by: left)
      position = CGPoint(x: target.x + across.offset, y: target.y + down.offset)
      velocity = CGPoint(x: across.speed, y: down.speed)
    }
    let rests =
      glide == nil && hypot(position.x - target.x, position.y - target.y) < Self.near
      && hypot(velocity.x, velocity.y) < Self.slow
    if rests {
      position = target
      velocity = .zero
    }
    return rests
  }

  // Where it goes now: on its glide where it glides, else its target.
  private var goal: CGPoint {
    guard let glide else {
      return target
    }
    let done = glide.run / glide.length
    return CGPoint(
      x: glide.from.x + (target.x - glide.from.x) * done,
      y: glide.from.y + (target.y - glide.from.y) * done
    )
  }

  // A spring with no bounce following a goal that moves at an even `goal` speed, from `offset` off it at `speed`,
  // `elapsed` on: about the lag such a spring settles at, 2 × speed / ω behind, it moves as a spring at rest there
  // does, so the step is exact whatever the refresh.
  private static func follow(
    _ offset: CGFloat,
    speed: CGFloat,
    goal: CGFloat,
    pace: CGFloat,
    by elapsed: CGFloat
  ) -> (offset: CGFloat, speed: CGFloat) {
    let lag = 2 * goal / pace
    let step = CriticalSpring.step(offset + lag, speed: speed - goal, pace: pace, by: elapsed)
    return (step.offset - lag, step.speed + goal)
  }
}
