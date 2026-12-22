/// The button in Open's place on the page of a Mac that can't be opened now: looks for the Macs again.
public struct MacPageLookState: Equatable, Sendable {
  /// "Look Again", or "Looking…" while a look is under way.
  public var title: String
  /// Whether a look is under way: it says so, and can't be pressed.
  public var isLooking: Bool

  /// Creates the button.
  public init(title: String, isLooking: Bool) {
    self.title = title
    self.isLooking = isLooking
  }
}
