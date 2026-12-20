/// A button of the home that adds a Mac: its words, its symbol, and what it sends.
public struct HomeAction: Equatable, Sendable {
  /// "Scan Code".
  public var title: String
  /// The SF Symbol before the words, or alone where the button shows no words; nil for the words alone.
  public var symbol: String?
  /// What a tap sends.
  public var event: MobileEvent

  /// Creates the button.
  public init(title: String, symbol: String?, event: MobileEvent) {
    self.title = title
    self.symbol = symbol
    self.event = event
  }
}
