/// What the card of the Mac opened last says when the Mac didn't answer, or isn't sharing: why it may be, what to check
/// on it, and Try Again in place of Watch. Never a button that wakes or unlocks the Mac.
public struct HomeTroubleState: Equatable, Sendable {
  /// "It may be asleep, off, or not sharing. On Studio, check:".
  public var intro: String
  /// What to check, a line each; none where the intro says the one thing to do.
  public var checks: [HomeCheckState]

  /// Creates the words.
  public init(intro: String, checks: [HomeCheckState]) {
    self.intro = intro
    self.checks = checks
  }
}
