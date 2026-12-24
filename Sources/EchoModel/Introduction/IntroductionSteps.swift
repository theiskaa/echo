/// Where a page stands among the introduction's steps, which the marks at the window's foot show.
public struct IntroductionSteps: Equatable, Sendable {
  /// Which step it is, from 1.
  public var present: Int
  /// How many there are.
  public var count: Int
  /// What VoiceOver says for the marks, as "Step 2 of 3".
  public var spoken: String

  /// Creates the steps.
  public init(present: Int, count: Int, spoken: String) {
    self.present = present
    self.count = count
    self.spoken = spoken
  }
}
