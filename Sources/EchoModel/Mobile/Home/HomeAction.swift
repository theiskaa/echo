/// A button of the home that adds a Mac: its words, its symbol, and what it sends.
public struct HomeAction: Equatable, Sendable {
  /// "Scan Code".
  public var title: String
  /// The SF Symbol before the words, or alone where the button shows no words; nil for the words alone.
  public var symbol: String?
  /// What a tap sends.
  public var event: MobileEvent
  /// Whether the button with its words on the home with no Mac is the one thing to do there, drawn in blue; not
  /// while a Mac found nearby is. The home's other buttons don't read it.
  public var isPrimary: Bool

  /// Creates the button.
  public init(title: String, symbol: String?, event: MobileEvent, isPrimary: Bool = true) {
    self.title = title
    self.symbol = symbol
    self.event = event
    self.isPrimary = isPrimary
  }
}
