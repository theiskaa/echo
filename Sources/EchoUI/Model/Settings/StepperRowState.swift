/// A row that ends in the value it stands at, shown, and a stepper that moves it a step at a time: "Delay Until Repeat
/// 0.5s".
public struct StepperRowState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// How many steps it has, two at least.
  public var steps: Int
  /// The step it is at, from the first.
  public var step: Int
  /// The value at that step, as shown and as VoiceOver reads it.
  public var value: String

  /// Creates the row.
  public init(title: String, steps: Int, step: Int, value: String) {
    self.title = title
    self.steps = steps
    self.step = step
    self.value = value
  }
}
