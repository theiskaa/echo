/// A row that is a slider between two ends, moved a step at a time: Trackpad mode's Speed, and Text Size.
public struct SliderRowState: Equatable, Sendable {
  /// What it goes between, as the symbols at its ends show.
  public enum Ends: Sendable {
    /// Slow and fast.
    case speed
    /// Small letters and large ones.
    case textSize
  }

  /// Its title, before the slider, which VoiceOver reads for the slider.
  public var title: String
  /// How many steps it has, two at least.
  public var steps: Int
  /// The step it is at, from the first.
  public var step: Int
  /// The step as VoiceOver reads it, in words: "3 of 5".
  public var spoken: String
  /// What it goes between.
  public var ends: Ends

  /// Creates the row.
  public init(title: String, steps: Int, step: Int, spoken: String, ends: Ends = .speed) {
    self.title = title
    self.steps = steps
    self.step = step
    self.spoken = spoken
    self.ends = ends
  }
}
