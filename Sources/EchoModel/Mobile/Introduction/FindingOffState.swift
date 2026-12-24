/// Why Echo can't look for the person's Mac, on a card of its own: Local Network is off for Echo.
public struct FindingOffState: Equatable, Sendable {
  /// The SF Symbol on its tile.
  public var symbol: String
  /// "Local Network is off".
  public var title: String
  /// What Echo needs it for.
  public var detail: String
  /// "Open Settings", which opens Echo's page in the system's settings.
  public var openSettings: String

  /// Creates the card.
  public init(symbol: String, title: String, detail: String, openSettings: String) {
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.openSettings = openSettings
  }
}
