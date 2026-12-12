/// A button of the home while this device knows no Mac: its words, its symbol, and what it sends.
public struct HomeEmptyAction: Equatable, Sendable {
  /// "Scan Code".
  public var title: String
  /// The SF Symbol before the words.
  public var symbol: String
  /// What a tap sends.
  public var event: MobileEvent

  /// Creates the button.
  public init(title: String, symbol: String, event: MobileEvent) {
    self.title = title
    self.symbol = symbol
    self.event = event
  }
}
