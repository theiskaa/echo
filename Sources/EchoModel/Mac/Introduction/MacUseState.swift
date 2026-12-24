/// One of the two things a Mac may be for, on the introduction's page that asks.
public struct MacUseState: Equatable, Sendable {
  /// Its symbol.
  public var symbol: String
  /// What it is, and what that means.
  public var line: IntroductionLine

  /// Creates the choice.
  public init(symbol: String, line: IntroductionLine) {
    self.symbol = symbol
    self.line = line
  }
}
