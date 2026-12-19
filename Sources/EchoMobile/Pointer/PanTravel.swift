import CoreGraphics

/// A pan's movement between its readings, taken from its whole translation, which is never set back: setting it back
/// sets the pan's speed to zero too, and a trackpad's scroll ends with no movement of its own, so the speed its lift
/// coasts at would be lost. Pure.
nonisolated struct PanTravel {
  private var last = CGPoint.zero

  /// The movement since the last reading.
  ///
  /// - Parameters:
  ///   - translation: The pan's whole translation now.
  ///   - began: Whether the pan began with this reading, which starts from nothing.
  /// - Returns: The movement since the last reading, in the translation's points.
  mutating func step(to translation: CGPoint, began: Bool) -> CGPoint {
    let from = began ? .zero : last
    last = translation
    return CGPoint(x: translation.x - from.x, y: translation.y - from.y)
  }
}
