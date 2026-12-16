import CoreGraphics
import EchoUI
import SwiftUI

/// A window's frame on its way from one frame to another over a time, on the strong curve every move uses or on the
/// sidebar's spring (``FrameCurve``): where it is at each moment, how fast it goes, and exactly the frame it goes to
/// once the time is up.
nonisolated struct FramePath: Equatable {
  /// Where it sets off.
  let from: CGRect
  /// Where it goes.
  let to: CGRect
  /// How long it takes, in seconds.
  let duration: Double
  /// The curve it moves on.
  var curve = FrameCurve.strong
  /// How fast it is already going as it sets off, in points a second for each of the frame's edges: on the spring, a
  /// move that takes over from another keeps its speed, as the sidebar's spring does.
  var velocity = CGRect.AnimatableData.zero

  // The curve's two control points, as Core Animation takes them; it starts at 0, 0 and ends at 1, 1.
  private static let controls = (x1: Motion.curve.0, y1: Motion.curve.1, x2: Motion.curve.2, y2: Motion.curve.3)
  // How near the frame it goes to, in points, a spring that sets off already moving has come to rest.
  private static let settled = 0.5
  // How closely the curve's time is solved for a share of the duration: far under a point on any screen.
  private static let tolerance = 1e-6
  // How many halvings at most: each halves the error, and 24 take it far under the tolerance.
  private static let steps = 24
  // A cubic curve's two middle terms are each weighted three times.
  private static let weight = 3.0

  /// The frame `elapsed` seconds after setting off.
  ///
  /// - Parameter elapsed: The seconds since it set off.
  /// - Returns: The frame.
  func frame(at elapsed: Double) -> CGRect {
    guard duration > 0, elapsed < duration else {
      return to
    }
    let time = max(elapsed, 0)
    switch curve {
    case .strong:
      let share = CGFloat(Self.eased(time / duration))
      return CGRect(
        x: from.minX + (to.minX - from.minX) * share,
        y: from.minY + (to.minY - from.minY) * share,
        width: from.width + (to.width - from.width) * share,
        height: from.height + (to.height - from.height) * share
      )
    case .slide:
      var frame = from
      frame.animatableData += Motion.slideSpring.value(target: way, initialVelocity: velocity, time: time)
      return frame
    }
  }

  /// How fast the frame goes `elapsed` seconds after setting off, in points a second for each of its edges: on the
  /// spring, its speed there; on the strong curve, which no move takes over from, and once there, none.
  ///
  /// - Parameter elapsed: The seconds since it set off.
  /// - Returns: The speed.
  func velocity(at elapsed: Double) -> CGRect.AnimatableData {
    guard curve == .slide, duration > 0, elapsed < duration else {
      return .zero
    }
    return Motion.slideSpring.velocity(target: way, initialVelocity: velocity, time: max(elapsed, 0))
  }

  /// The sidebar's slide from `from` to `to`: on its spring, until the spring has settled, keeping the speed it is
  /// already going at; at once under Reduce Motion, as the sidebar is.
  ///
  /// - Parameters:
  ///   - from: Where it sets off.
  ///   - to: Where it goes.
  ///   - still: Whether Reduce Motion is on.
  ///   - velocity: How fast it is already going, as when it takes over from another slide.
  /// - Returns: The path.
  static func slide(
    from: CGRect,
    to: CGRect,
    still: Bool,
    velocity: CGRect.AnimatableData = .zero
  ) -> FramePath {
    let way = to.animatableData - from.animatableData
    let settling = max(
      Motion.slideSpring.settlingDuration,
      Motion.slideSpring.settlingDuration(target: way, initialVelocity: velocity, epsilon: settled)
    )
    let moving = velocity == .zero ? Motion.slideSpring.settlingDuration : settling
    return FramePath(
      from: from,
      to: to,
      duration: still ? 0 : moving,
      curve: .slide,
      velocity: still ? .zero : velocity
    )
  }

  // The way from where it sets off to where it goes, for each of the frame's edges.
  private var way: CGRect.AnimatableData {
    to.animatableData - from.animatableData
  }

  // How far along the curve is at `progress` of the time: the curve's x is solved for its parameter, by halving, as x
  // only grows along it, and its y read there.
  private static func eased(_ progress: Double) -> Double {
    var low: Double = 0
    var high: Double = 1
    var parameter = progress
    for _ in 0..<steps {
      let x = bezier(parameter, controls.x1, controls.x2)
      if abs(x - progress) < tolerance {
        break
      }
      if x < progress {
        low = parameter
      } else {
        high = parameter
      }
      parameter = (low + high) / 2
    }
    return bezier(parameter, controls.y1, controls.y2)
  }

  // One coordinate of the curve at `parameter`, from its two control values.
  private static func bezier(_ parameter: Double, _ first: Double, _ second: Double) -> Double {
    let rest = 1 - parameter
    let middle = rest * rest * parameter * first + rest * parameter * parameter * second
    return middle * weight + parameter * parameter * parameter
  }
}
