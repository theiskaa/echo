/// One thing to check on a Mac that didn't answer, on the card of the Mac opened last: a symbol and a sentence.
public struct HomeCheckState: Equatable, Sendable, Identifiable {
  /// The SF Symbol before the sentence.
  public var symbol: String
  /// "It's awake and on power."
  public var text: String

  /// Its sentence, which no other check on the card has.
  public var id: String { text }

  /// Creates the check.
  public init(symbol: String, text: String) {
    self.symbol = symbol
    self.text = text
  }
}
