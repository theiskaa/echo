import CoreGraphics
import Foundation

/// The speed handed to a spring with no bounce, so it never overshoots its target nor first moves away from it: the
/// speed toward the target, held between none and the spring's own pace, `ω` times the distance, with `ω` two pi over
/// its response. Pure.
package enum SpringSpeed {
  /// The speed to start a spring at.
  ///
  /// - Parameters:
  ///   - speed: The speed it is handed, toward larger values when more than zero.
  ///   - from: Where it starts.
  ///   - to: Its target.
  ///   - response: Its response, in seconds.
  /// - Returns: The speed toward the target, held as above; in the same sign as the way to the target.
  package static func start(_ speed: CGFloat, from: CGFloat, to: CGFloat, response: CGFloat) -> CGFloat {
    let distance = to - from
    guard distance != 0, response > 0 else {
      return .zero
    }
    let toward = distance > 0 ? speed : -speed
    let most = CriticalSpring.pace(response: response) * abs(distance)
    let held = min(max(toward, .zero), most)
    return distance > 0 ? held : -held
  }
}
