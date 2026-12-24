/// A row that is a slider between a slow end and a fast one, moved a step at a time: Trackpad mode's Speed.
public struct SliderRowState: Equatable, Sendable {
  /// Its title, before the slider, which VoiceOver reads for the slider.
  public var title: String
  /// How many steps it has, two at least.
  public var steps: Int
  /// The step it is at, from the first.
  public var step: Int
  /// The step as VoiceOver reads it, in words: "3 of 5".
  public var spoken: String

  /// Creates the row.
  public init(title: String, steps: Int, step: Int, spoken: String) {
    self.title = title
    self.steps = steps
    self.step = step
    self.spoken = spoken
  }
}
