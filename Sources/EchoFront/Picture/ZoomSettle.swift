import CoreGraphics
import Foundation

/// A zoom coming to rest once let go or asked for: the scale of the picture's view and where the scroll view seems
/// scrolled to, carried from where they are to where they rest on a spring with no bounce, so each refresh can show
/// them as a transform of what is already drawn. It starts at the speed it is handed, the scale's growth as a share
/// of itself a second, as a pinch or a settle sent on tells it, held as a spring with no bounce takes it
/// (``SpringSpeed``), so it never passes its target nor first moves away from it. Pure.
package struct ZoomSettle {
  /// The scale it starts at.
  package let fromScale: CGFloat
  /// The scale it rests at.
  package let toScale: CGFloat
  /// Where it seems scrolled to as it starts.
  package let fromOffset: CGPoint
  /// Where it rests scrolled to.
  package let toOffset: CGPoint
  /// How fast the scale grows as it starts, as a share of itself a second; less than zero as it shrinks.
  package let speed: CGFloat
  /// The spring's response, in seconds.
  package let response: CGFloat

  /// Creates the settle.
  ///
  /// - Parameters:
  ///   - fromScale: The scale it starts at.
  ///   - toScale: The scale it rests at.
  ///   - fromOffset: Where it seems scrolled to as it starts.
  ///   - toOffset: Where it rests scrolled to.
  ///   - speed: How fast the scale grows as it starts, as a share of itself a second; less than zero as it shrinks.
  ///   - response: The spring's response, in seconds.
  package init(
    fromScale: CGFloat,
    toScale: CGFloat,
    fromOffset: CGPoint,
    toOffset: CGPoint,
    speed: CGFloat,
    response: CGFloat
  ) {
    self.fromScale = fromScale
    self.toScale = toScale
    self.fromOffset = fromOffset
    self.toOffset = toOffset
    self.speed = speed
    self.response = response
  }

  // What is left of the way once it counts as at rest.
  private static let rest: CGFloat = 0.001

  /// Where it stands `elapsed` seconds after it began.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The scale, the offset, and whether it is at rest.
  package func step(at elapsed: CGFloat) -> (scale: CGFloat, offset: CGPoint, rests: Bool) {
    let left = left(at: elapsed).share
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

  /// How fast the scale grows `elapsed` seconds after it began, as a share of itself a second, as a pinch tells its
  /// speed: what a settle sent on to another target is let go at.
  ///
  /// - Parameter elapsed: The time since it began, in seconds.
  /// - Returns: The speed; less than zero while the scale shrinks.
  package func speed(at elapsed: CGFloat) -> CGFloat {
    let scale = step(at: elapsed).scale
    return scale > 0 ? (fromScale - toScale) * left(at: elapsed).speed / scale : .zero
  }

  // How fast it starts, as a share of the way a second: the speed it is handed, in the scale's own measure, toward
  // where it rests and no faster than the spring's pace takes.
  private var start: CGFloat {
    let way = toScale - fromScale
    guard way != 0 else {
      return .zero
    }
    return SpringSpeed.start(speed * fromScale, from: fromScale, to: toScale, response: response) / way
  }

  // The share of the way left, and how fast it changes a second: a spring's with no bounce, from the whole way left
  // at the speed it starts at.
  private func left(at elapsed: CGFloat) -> (share: CGFloat, speed: CGFloat) {
    guard response > 0 else {
      return (.zero, .zero)
    }
    let pace = CriticalSpring.pace(response: response)
    let left = CriticalSpring.step(1, speed: -start, pace: pace, by: max(elapsed, .zero))
    return (left.offset, left.speed)
  }
}
