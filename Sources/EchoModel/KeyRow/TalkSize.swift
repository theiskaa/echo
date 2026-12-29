/// How large the words are that the person says as they talk to type, as they chose in Settings › Keyboard: five steps,
/// the middle the standard. Each is a share of the system's text size, so the words grow with that too.
public enum TalkSize: Int, CaseIterable, Sendable {
  /// The five, from the smallest.
  case smallest, smaller, standard, larger, largest

  /// The size at a step of Settings' slider, the nearest one for a step it doesn't have.
  ///
  /// - Parameter step: The step, from the smallest.
  public init(step: Int) {
    let sizes = Self.allCases
    self = sizes[min(max(step, .zero), sizes.count - 1)]
  }
}
