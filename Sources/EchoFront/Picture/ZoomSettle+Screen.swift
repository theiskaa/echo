import CoreGraphics
import Foundation

extension ZoomSettle {
  // A move this share of what shows across its corner, or less, is a snap and takes the short response; this share or
  // more is a long move and takes the long one; between, a response between them by the log of the share. A snap onto
  // 100% from 8% off it moves the corner of what shows by about that share; a zoom from Fit to 100% by most of it.
  private static let snapShare: CGFloat = 0.08
  private static let longShare: CGFloat = 0.5

  /// The farthest any point of what shows moves on the screen, in points, from the picture at `scale` scrolled to
  /// `offset` to it at `toScale` scrolled to `toOffset`: at a corner of what shows, as each point of the picture moves
  /// on a line.
  ///
  /// - Parameters:
  ///   - scale: The scale now.
  ///   - offset: Where it seems scrolled to now.
  ///   - toScale: The scale it goes to.
  ///   - toOffset: Where it goes scrolled to.
  ///   - room: The size of what shows, in points.
  /// - Returns: How far, in points.
  static func shift(
    scale: CGFloat,
    offset: CGPoint,
    to toScale: CGFloat,
    _ toOffset: CGPoint,
    room: CGSize
  ) -> CGFloat {
    guard scale > 0 else {
      return .zero
    }
    let grows = toScale / scale
    let across = farthest(grows, from: offset.x, to: toOffset.x, side: room.width)
    let down = farthest(grows, from: offset.y, to: toOffset.y, side: room.height)
    return hypot(across, down)
  }

  /// The fastest any point of what shows moves on the screen at `pose`, in points a second: a point of the picture at
  /// `at` on the screen moves at `(at + offset)·speed − drift`, fastest at a corner.
  ///
  /// - Parameter pose: Where it stands and how fast it moves.
  /// - Returns: How fast, in points a second.
  func fastest(_ pose: Pose) -> CGFloat {
    let across = Self.fastest(pose.offset.x, speed: pose.speed, drift: pose.drift.x, side: room.width)
    let down = Self.fastest(pose.offset.y, speed: pose.speed, drift: pose.drift.y, side: room.height)
    return hypot(across, down)
  }

  /// The response for a move of `way` points on the screen in `room`: the short one for a snap, the long one for a long
  /// move, between them by the log of its share of what shows across its corner; the long one where the room isn't
  /// known, and the short one for no move.
  ///
  /// - Parameters:
  ///   - way: How far what shows moves, in points.
  ///   - room: The size of what shows, in points.
  ///   - long: The response for a long move, in seconds.
  ///   - short: The response for a snap, in seconds.
  /// - Returns: The response, in seconds.
  static func response(for way: CGFloat, room: CGSize, long: CGFloat, short: CGFloat) -> CGFloat {
    let corner = hypot(room.width, room.height)
    guard corner > 0 else {
      return long
    }
    guard way > 0 else {
      return short
    }
    let along = log(way / corner / snapShare) / log(longShare / snapShare)
    return short + (long - short) * min(max(along, .zero), 1)
  }

  // Along one side, a point `at` from its start moves by `at·(grows − 1) + from·grows − to`: farthest at an end.
  private static func farthest(_ grows: CGFloat, from: CGFloat, to: CGFloat, side: CGFloat) -> CGFloat {
    let start = from * grows - to
    return max(abs(start), abs(start + side * (grows - 1)))
  }

  // Along one side, fastest at an end.
  private static func fastest(_ offset: CGFloat, speed: CGFloat, drift: CGFloat, side: CGFloat) -> CGFloat {
    max(abs(offset * speed - drift), abs((offset + side) * speed - drift))
  }
}
