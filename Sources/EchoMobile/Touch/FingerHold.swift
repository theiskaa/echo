/// Whether the stage's finger gestures hold off, so nothing a finger began goes to the Mac: from a finger landing on a
/// control over the picture, the zoom hint or the map, while it shows or fades, from another finger letting go of a
/// press one held on the pad, and from control starting or stopping
/// or the way fingers point changing with fingers down, until every finger lifts. The hold cuts short what the fingers
/// had under way as it begins, so a gesture of two fingers with one on a control sends nothing, and a tap begun while
/// watching never clicks once control starts. The watch of every finger still counts them, which is how the hold knows
/// they all lifted. Pure.
nonisolated struct FingerHold {
  /// Whether the fingers' gestures hold off now.
  private(set) var holds = false

  /// A finger landed on a control over the picture, or another finger let go of a press one held on the pad.
  ///
  /// - Returns: Whether the fingers' gestures under way are cut short now, as the hold begins; once only.
  mutating func holdOff() -> Bool {
    defer { holds = true }
    return !holds
  }

  /// Control started or stopped, or the way fingers point changed, as when the device turns. What the fingers had
  /// under way is cut short whatever this says.
  ///
  /// - Parameter fingersDown: Whether any finger is on the stage, which holds the gestures off until it lifts.
  mutating func switched(fingersDown: Bool) {
    holds = holds || fingersDown
  }

  /// Whether a finger's gesture takes a touch that landed on the picture: none while the hold stands, though the
  /// watch of every finger always does.
  ///
  /// - Parameter watches: Whether the gesture is the watch.
  /// - Returns: Whether it takes it.
  func takes(watches: Bool) -> Bool {
    watches || !holds
  }

  /// Every finger lifted: the hold ends.
  mutating func lifted() {
    holds = false
  }
}
