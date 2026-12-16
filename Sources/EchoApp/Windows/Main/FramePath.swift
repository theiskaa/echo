import CoreGraphics
import EchoUI
import SwiftUI

/// A window's frame on its way from one frame to another over a time, on the strong curve every move uses or on the
/// sidebar's spring (``FrameCurve``): where it is at each moment, and exactly the frame it goes to once the time is up.
nonisolated struct FramePath: Equatable {
  /// Where it sets off.
  let from: CGRect
  /// Where it goes.
  let to: CGRect
  /// How long it takes, in seconds.
  let duration: Double
  /// The curve it moves on.
  var curve = FrameCurve.strong

  // The curve's two control points, as Core Animation takes them; it starts at 0, 0 and ends at 1, 1.
  private static let controls = (x1: Motion.curve.0, y1: Motion.curve.1, x2: Motion.curve.2, y2: Motion.curve.3)
  // The whole way, which the spring runs to from nothing.
  private static let whole = 1.0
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
    let share = CGFloat(share(at: max(elapsed, 0)))
    return CGRect(
      x: from.minX + (to.minX - from.minX) * share,
      y: from.minY + (to.minY - from.minY) * share,
      width: from.width + (to.width - from.width) * share,
      height: from.height + (to.height - from.height) * share
    )
  }

  /// The sidebar's slide from `from` to `to`: on its spring, until the spring has settled; at once under Reduce Motion,
  /// as the sidebar is.
  ///
  /// - Parameters:
  ///   - from: Where it sets off.
  ///   - to: Where it goes.
  ///   - still: Whether Reduce Motion is on.
  /// - Returns: The path.
  static func slide(from: CGRect, to: CGRect, still: Bool) -> FramePath {
    FramePath(from: from, to: to, duration: still ? 0 : Motion.slideSpring.settlingDuration, curve: .slide)
  }

  // How far along the way the frame is `elapsed` seconds after setting off, on the path's curve.
  private func share(at elapsed: Double) -> Double {
    switch curve {
    case .strong: Self.eased(elapsed / duration)
    case .slide: Motion.slideSpring.value(target: Self.whole, time: elapsed)
    }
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
