import CoreGraphics
import Foundation

/// A zoom coming to rest once let go or asked for: the scale of the picture's view and where the scroll view seems
/// scrolled to, carried from where they are to where they rest on a spring with no bounce, so each refresh can show
/// them as a transform of what is already drawn. It starts at the speed it is handed, as a share of the way a second,
/// which the spring's own pace bounds (``SpringSpeed``), and never passes its target. Pure.
nonisolated struct ZoomSettle {
  /// The scale it starts at.
  let fromScale: CGFloat
  /// The scale it rests at.
  let toScale: CGFloat
  /// Where it seems scrolled to as it starts.
  let fromOffset: CGPoint
  /// Where it rests scrolled to.
  let toOffset: CGPoint
  /// How fast it starts, as a share of the way a second.
  let speed: CGFloat
  /// The spring's response, in seconds.
  let response: CGFloat

  // What is left of the way once it counts as at rest.
  private static let rest: CGFloat = 0.001

  /// Where it stands `elapsed` seconds after it began.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The scale, the offset, and whether it is at rest.
  func step(at elapsed: CGFloat) -> (scale: CGFloat, offset: CGPoint, rests: Bool) {
    let left = remaining(at: max(elapsed, .zero))
    let rests = left < Self.rest
    let done = rests ? 1 : 1 - left
    return (
      fromScale + (toScale - fromScale) * done,
      CGPoint(
        x: fromOffset.x + (toOffset.x - fromOffset.x) * done,
        y: fromOffset.y + (toOffset.y - fromOffset.y) * done
      ),
      rests
    )
  }

  // The share of the way left: a critically damped spring's, `(1 + (ω - v)t)·e^(−ωt)`.
  private func remaining(at elapsed: CGFloat) -> CGFloat {
    guard response > 0 else {
      return .zero
    }
    let pace = 2 * .pi / response
    return (1 + (pace - min(speed, pace)) * elapsed) * exp(-pace * elapsed)
  }
}
