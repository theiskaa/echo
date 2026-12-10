/// A row with a slider of steps under its title, its ends named, as "Long" to "Short".
public struct SliderRowState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// How many steps the slider has, two at least.
  public var steps: Int
  /// The step it is at, from the first.
  public var step: Int
  /// The first step's end.
  public var least: String
  /// The last step's end.
  public var most: String
  /// What VoiceOver reads for the step it is at.
  public var value: String

  /// Creates the row.
  public init(title: String, steps: Int, step: Int, least: String, most: String, value: String) {
    self.title = title
    self.steps = steps
    self.step = step
    self.least = least
    self.most = most
    self.value = value
  }
}
