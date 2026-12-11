import CoreGraphics
import Foundation

/// The finger's speed that speeds Trackpad mode's pointer up, smoothed. A pan's own speed jumps from one touch to the
/// next, so a gain read from it surges and the pointer leaps; an average that weighs each reading by the time since the
/// last follows a real change of pace within about ``memory`` and none of the jumps. It starts from rest as a finger
/// lands. Pure.
nonisolated struct PointerSpeed {
  /// How long a reading takes to fade to about a third of its weight: four frames at 60 Hz, eight at 120 Hz.
  /// Unmeasured, within the 50 to 80 ms that smooths a pan's jumps without lagging a flick.
  static let memory = Duration.milliseconds(64)

  private var speed: CGFloat = .zero
  private var at: Duration?

  /// A finger landed: the speed starts from rest, then.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func landed(at time: Duration) {
    speed = .zero
    at = time
  }

  /// A new reading of the finger's speed.
  ///
  /// - Parameters:
  ///   - reading: The speed the pan says now, in points a second.
  ///   - time: When, on the touches' clock.
  /// - Returns: The smoothed speed, in points a second.
  mutating func read(_ reading: CGFloat, at time: Duration) -> CGFloat {
    let elapsed = at.map { max(.zero, (time - $0) / Self.memory) } ?? .zero
    at = time
    speed += (reading - speed) * CGFloat(1 - exp(-elapsed))
    return speed
  }
}
