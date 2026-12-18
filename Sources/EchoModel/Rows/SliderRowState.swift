/// A row that is a slider between a slow end and a fast one, moved a step at a time: Tracking Speed's.
public struct SliderRowState: Equatable, Sendable {
  /// Its title, which VoiceOver reads for the slider.
  public var title: String
  /// How many steps it has, two at least.
  public var steps: Int
  /// The step it is at, from the first.
  public var step: Int
  /// The step as VoiceOver reads it, in words: "3 of 5".
  public var spoken: String
  /// Its symbol, in its tile before the slider; nil where the row has none.
  public var symbol: String?

  /// Creates the row.
  public init(title: String, steps: Int, step: Int, spoken: String, symbol: String? = nil) {
    self.title = title
    self.steps = steps
    self.step = step
    self.spoken = spoken
    self.symbol = symbol
  }
}
