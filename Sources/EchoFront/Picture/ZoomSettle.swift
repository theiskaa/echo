import CoreGraphics
import Foundation

/// A zoom coming to rest once let go or asked for: the scale of the picture's view and where the scroll view seems
/// scrolled to, carried from where they are to where they rest on springs with no bounce, so each refresh can show
/// them as a transform of what is already drawn. The scale moves in log, so halving and doubling take the same time.
/// Let go, the offset follows the scale about the one point of the picture that shows in the same place at both ends,
/// which so stays still where that point is in sight, any way left past it going on a spring of its own, and the
/// scale starts at the speed it is handed: toward its rest no faster than a spring with no bounce takes without
/// passing it, and away from it slowing within a short way before it turns back (``SpringSpeed``). Sent on from
/// another settle, both go on at the speeds they have, so what shows keeps its speed on the screen and a turn slows
/// and turns back rather than stopping. The picture, at the size it has as it moves, never leaves what shows
/// uncovered, nor leaves it where smaller, by more than it does where it starts or rests. Its response goes with how
/// far what shows moves on the screen, so a snap onto a stop is quicker than a long move, and it rests once what shows
/// is within a fraction of a point of its rest and all but still, at once where nothing is left to move. Pure.
package struct ZoomSettle {
  /// The scale it starts at.
  package let fromScale: CGFloat
  /// The scale it rests at.
  package let toScale: CGFloat
  /// Where it seems scrolled to as it starts.
  package let fromOffset: CGPoint
  /// Where it rests scrolled to.
  package let toOffset: CGPoint
  /// The springs' response, in seconds, as chosen for how far it moves.
  package let response: CGFloat
  // How far the offset goes for each step of the scale, so the point that shows in the same place at both ends stays;
  // none for a settle sent on, whose offset moves on its own.
  private let carry: CGPoint
  // The way left in log scale as it starts, and its speed then, a second.
  private let scaleLeft: CGFloat
  private let scaleSpeed: CGFloat
  // The offset's way left past where the scale carries it as it starts, and its speed then, in points a second.
  private let driftLeft: CGPoint
  private let driftSpeed: CGPoint
  // What shows, from the top left the offset counts from, and the picture's view as laid out, in points.
  let room: CGSize
  private let picture: CGSize?
  // Its pace, ω, a second.
  private let pace: CGFloat

  /// Where a settle stands at a moment and how fast it moves.
  struct Pose {
    /// The scale.
    let scale: CGFloat
    /// Where it seems scrolled to.
    let offset: CGPoint
    /// How fast the scale grows, in log a second.
    let speed: CGFloat
    /// How fast the offset moves, in points a second.
    let drift: CGPoint
  }

  /// Creates the settle.
  ///
  /// - Parameters:
  ///   - fromScale: The scale it starts at.
  ///   - toScale: The scale it rests at.
  ///   - fromOffset: Where it seems scrolled to as it starts.
  ///   - toOffset: Where it rests scrolled to.
  ///   - speed: How fast the scale grows as it starts, as a share of itself a second; less than zero as it shrinks.
  ///   - drift: How fast the offset moves as it starts, in points a second, for a settle sent on from another, which
  ///     goes on at both its speeds as they are; nil for as the scale carries it about the point that stays still, as
  ///     a pinch let go about its anchor does, its speed held as ``SpringSpeed`` says.
  ///   - room: The size of what shows, in points, by which what moves on the screen is measured.
  ///   - picture: The picture's view as laid out, in points, which it never lets leave what shows uncovered where it
  ///     is larger, nor leave it where smaller, past where it starts and rests; nil for no such hold.
  ///   - response: The springs' response for a long move, in seconds.
  ///   - snap: The response for a short one, as a snap onto a stop; nil for `response` whatever the move.
  package init(
    fromScale: CGFloat,
    toScale: CGFloat,
    fromOffset: CGPoint,
    toOffset: CGPoint,
    speed: CGFloat,
    drift: CGPoint? = nil,
    room: CGSize,
    picture: CGSize? = nil,
    response: CGFloat,
    snap: CGFloat? = nil
  ) {
    self.fromScale = fromScale
    self.toScale = toScale
    self.fromOffset = fromOffset
    self.toOffset = toOffset
    self.room = room
    self.picture = picture
    let way = Self.shift(scale: fromScale, offset: fromOffset, to: toScale, toOffset, room: room)
    let response = Self.response(for: way, room: room, long: response, short: snap ?? response)
    self.response = response
    pace = CriticalSpring.pace(response: response)
    let logs = (from: Self.log(fromScale), to: Self.log(toScale))
    let scales = abs(logs.to - logs.from) > Self.sameScale
    scaleLeft = scales ? logs.from - logs.to : .zero
    switch (drift, scales) {
    case (let drift?, _):
      // Sent on from another settle: both go on at the speeds they have, which is that settle going on to where it
      // rested and a spring from rest carrying it on to here, so a turn slows and turns back short of that rest.
      carry = .zero
      scaleSpeed = speed
      driftLeft = CGPoint(x: fromOffset.x - toOffset.x, y: fromOffset.y - toOffset.y)
      driftSpeed = drift
    case (nil, true):
      // The point that shows in the same place at both ends, held to one in sight where it rests: scales a hair apart
      // would put it far off, and the offset would race about it; what that leaves of the way goes on its own.
      let grows = fromScale - toScale
      let still = CGPoint(
        x: Self.inSight((fromOffset.x - toOffset.x) / grows, at: toScale, toOffset.x, side: room.width),
        y: Self.inSight((fromOffset.y - toOffset.y) / grows, at: toScale, toOffset.y, side: room.height)
      )
      carry = still
      scaleSpeed = SpringSpeed.start(speed, from: logs.from, to: logs.to, response: response, turn: Self.scaleTurn)
      driftLeft = CGPoint(
        x: fromOffset.x - toOffset.x - still.x * grows,
        y: fromOffset.y - toOffset.y - still.y * grows
      )
      driftSpeed = .zero
    case (nil, false):
      // With no scale to go no point stays still for a scale's speed to move about: the offset moves alone.
      carry = .zero
      scaleSpeed = .zero
      driftLeft = CGPoint(x: fromOffset.x - toOffset.x, y: fromOffset.y - toOffset.y)
      driftSpeed = .zero
    }
  }

  // Scales nearer than this in log count as one, so the settle only moves the offset.
  private static let sameScale: CGFloat = 0.000_001
  // How far a scale let go away from where it rests goes on before it turns back, in log: a twentieth.
  private static let scaleTurn: CGFloat = 0.05
  // Within this of where it rests, in points on the screen, half a pixel on a screen of two, and slower than this, in
  // points a second, it is at rest, as the view kept on the caret rests: what is left would never show.
  private static let near: CGFloat = 0.25
  private static let slow: CGFloat = 4

  /// Where it stands `elapsed` seconds after it began.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The scale, the offset, and whether it is at rest.
  package func step(at elapsed: CGFloat) -> (scale: CGFloat, offset: CGPoint, rests: Bool) {
    let now = motion(at: elapsed)
    let moved = Self.shift(scale: now.scale, offset: now.offset, to: toScale, toOffset, room: room)
    let rests = !pace.isFinite || moved < Self.near && fastest(now) < Self.slow
    return rests ? (toScale, toOffset, true) : (now.scale, kept(now.offset, at: now.scale), false)
  }

  /// How fast the scale grows `elapsed` seconds after it began, as a share of itself a second, as a pinch tells its
  /// speed: what a settle sent on to another target is let go at.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The speed; less than zero while the scale shrinks.
  package func speed(at elapsed: CGFloat) -> CGFloat {
    motion(at: elapsed).speed
  }

  /// How fast the offset moves `elapsed` seconds after it began, in points a second: what a settle sent on to another
  /// target goes on at, so what shows keeps its speed on the screen.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The speed, across and down.
  package func drift(at elapsed: CGFloat) -> CGPoint {
    motion(at: elapsed).drift
  }

  /// How fast the scale grows and the offset moves `elapsed` seconds after it began, its springs solved once
  /// (``speed(at:)``, ``drift(at:)``).
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The scale's speed, as a share of itself a second, and the offset's, in points a second.
  package func velocity(at elapsed: CGFloat) -> (speed: CGFloat, drift: CGPoint) {
    let now = motion(at: elapsed)
    return (now.speed, now.drift)
  }

  // Where it stands and how fast it moves: the scale's speed in log a second, and the offset's in points.
  private func motion(at elapsed: CGFloat) -> Pose {
    guard pace.isFinite else {
      return Pose(scale: toScale, offset: toOffset, speed: .zero, drift: .zero)
    }
    let time = max(elapsed, .zero)
    let logScale = CriticalSpring.step(scaleLeft, speed: scaleSpeed, pace: pace, by: time)
    let scale = toScale * exp(logScale.offset)
    let across = CriticalSpring.step(driftLeft.x, speed: driftSpeed.x, pace: pace, by: time)
    let down = CriticalSpring.step(driftLeft.y, speed: driftSpeed.y, pace: pace, by: time)
    let grown = scale - toScale
    let grows = scale * logScale.speed
    return Pose(
      scale: scale,
      offset: CGPoint(x: toOffset.x + carry.x * grown + across.offset, y: toOffset.y + carry.y * grown + down.offset),
      speed: logScale.speed,
      drift: CGPoint(x: carry.x * grows + across.speed, y: carry.y * grows + down.speed)
    )
  }

  // The offset held where the picture at `scale` still covers what shows, or stays inside it where smaller, but for
  // as much as it leaves either side where it starts or rests.
  private func kept(_ offset: CGPoint, at scale: CGFloat) -> CGPoint {
    guard let picture else {
      return offset
    }
    return CGPoint(
      x: Self.kept(
        offset.x,
        side: picture.width,
        room: room.width,
        at: scale,
        ends: (fromScale, fromOffset.x),
        (toScale, toOffset.x)
      ),
      y: Self.kept(
        offset.y,
        side: picture.height,
        room: room.height,
        at: scale,
        ends: (fromScale, fromOffset.y),
        (toScale, toOffset.y)
      )
    )
  }

  // Along one side: between none and how far the picture reaches past what shows, at each scale, widened by how far
  // past that each end stands.
  private static func kept(
    _ offset: CGFloat,
    side: CGFloat,
    room: CGFloat,
    at scale: CGFloat,
    ends from: (scale: CGFloat, offset: CGFloat),
    _ to: (scale: CGFloat, offset: CGFloat)
  ) -> CGFloat {
    func band(_ scale: CGFloat) -> (low: CGFloat, high: CGFloat) {
      let past = side * scale - room
      return (min(past, .zero), max(past, .zero))
    }
    let (fromBand, toBand, band) = (band(from.scale), band(to.scale), band(scale))
    let below = min(from.offset - fromBand.low, to.offset - toBand.low, .zero)
    let above = max(from.offset - fromBand.high, to.offset - toBand.high, .zero)
    return min(max(offset, band.low + below), band.high + above)
  }

  // The point of the picture that shows in the same place at both ends, `still`, in its own points, held to one that
  // shows in what shows at `scale` scrolled to `offset`, along a side `side` long.
  private static func inSight(_ still: CGFloat, at scale: CGFloat, _ offset: CGFloat, side: CGFloat) -> CGFloat {
    guard scale > 0, still.isFinite else {
      return scale > 0 ? offset / scale : .zero
    }
    return min(max(still, offset / scale), (offset + side) / scale)
  }

  // The scale in log, held above none.
  private static func log(_ scale: CGFloat) -> CGFloat {
    Foundation.log(max(scale, .leastNormalMagnitude))
  }
}
