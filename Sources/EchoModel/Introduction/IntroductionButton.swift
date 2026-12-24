/// A button at the foot of a page of the introduction.
public struct IntroductionButton: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// What it does.
  public var event: MainEvent
  /// Whether it is drawn in the accent colour; else grey.
  public var isProminent: Bool
  /// Whether Return presses it. Never for an answer to a code.
  public var takesReturn: Bool

  /// Creates the button.
  public init(title: String, event: MainEvent, isProminent: Bool = false, takesReturn: Bool = false) {
    self.title = title
    self.event = event
    self.isProminent = isProminent
    self.takesReturn = takesReturn
  }
}
