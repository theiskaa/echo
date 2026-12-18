import CoreGraphics
import Foundation

/// The speed handed to a spring with no bounce, so it never overshoots its target and turns back within a short way:
/// the speed toward the target held to the spring's own pace, `ω` times the distance, with `ω` two pi over its
/// response, past which it would pass the target; the speed away from it held to `e·ω` times the way it may go on, as a
/// spring with no bounce that starts at its target at a speed `v` goes `v/(e·ω)` at most before it turns back. So a
/// settle turned round slows and turns rather than stopping at once. Pure.
package enum SpringSpeed {
  /// The speed to start a spring at.
  ///
  /// - Parameters:
  ///   - speed: The speed it is handed, toward larger values when more than zero.
  ///   - from: Where it starts.
  ///   - to: Its target.
  ///   - response: Its response, in seconds.
  ///   - turn: How far it may go on away from its target before it turns back; none to start from rest instead.
  /// - Returns: The speed, held as above.
  package static func start(
    _ speed: CGFloat,
    from: CGFloat,
    to: CGFloat,
    response: CGFloat,
    turn: CGFloat = .zero
  ) -> CGFloat {
    guard response > 0 else {
      return .zero
    }
    let pace = CriticalSpring.pace(response: response)
    let away = exp(1) * pace * turn
    let distance = to - from
    guard distance != 0 else {
      return min(max(speed, -away), away)
    }
    let toward = distance > 0 ? speed : -speed
    let held = min(max(toward, -away), pace * abs(distance))
    return distance > 0 ? held : -held
  }
}
