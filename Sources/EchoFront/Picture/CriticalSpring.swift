import CoreGraphics
import Foundation

/// A spring with no bounce, critically damped, which the zoom's settle and the view kept on the caret both move on:
/// from its target it stands at `(A + B·t)·e^(−ωt)`, with `A` where it stood, `B` its speed then plus ω times `A`,
/// and ω its pace, two pi over its response. Pure.
package enum CriticalSpring {
  /// A spring's pace, ω, a second.
  ///
  /// - Parameter response: Its response, in seconds.
  /// - Returns: The pace; without end for no response, which is at its target at once.
  package static func pace(response: CGFloat) -> CGFloat {
    response > 0 ? 2 * .pi / response : .infinity
  }

  /// Where a spring stands and how fast it moves, a time on.
  ///
  /// - Parameters:
  ///   - offset: Where it stands, from its target.
  ///   - speed: How fast it moves, a second.
  ///   - pace: Its pace.
  ///   - elapsed: The time, in seconds.
  /// - Returns: Where it stands from its target then, and its speed.
  package static func step(
    _ offset: CGFloat,
    speed: CGFloat,
    pace: CGFloat,
    by elapsed: CGFloat
  ) -> (offset: CGFloat, speed: CGFloat) {
    let lead = speed + pace * offset
    let decay = exp(-pace * elapsed)
    let next = (offset + lead * elapsed) * decay
    return (next, (lead - pace * (offset + lead * elapsed)) * decay)
  }
}
