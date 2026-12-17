/// The previous and next section's buttons before the section's name, which go up and down the sidebar's order.
public struct SettingsStepState: Equatable, Sendable {
  /// "Previous Section".
  public var previous: String
  /// "Next Section".
  public var next: String
  /// Whether there is a section above the one shown.
  public var hasPrevious: Bool
  /// Whether there is a section below the one shown.
  public var hasNext: Bool

  /// Creates the buttons' state.
  public init(previous: String, next: String, hasPrevious: Bool, hasNext: Bool) {
    self.previous = previous
    self.next = next
    self.hasPrevious = hasPrevious
    self.hasNext = hasNext
  }
}
