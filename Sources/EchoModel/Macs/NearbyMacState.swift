/// A Mac found nearby, on the pair page.
public struct NearbyMacState: Equatable, Sendable, Identifiable {
  /// Its row, by its address, which Pair sends.
  public var id: String
  /// Its name.
  public var name: String
  /// "Ready", "Sharing is off", "Offline".
  public var detail: String
  /// The SF Symbol for its kind.
  public var symbol: String
  /// The dot before the detail, if any.
  public var dot: PanelMac.Dot?
  /// Whether it is drawn faded, as an offline Mac is.
  public var isDimmed: Bool
  /// Whether Pair can be pressed: only while it can be opened.
  public var canPair: Bool

  /// Creates the row.
  public init(
    id: String,
    name: String,
    detail: String,
    symbol: String,
    dot: PanelMac.Dot?,
    isDimmed: Bool,
    canPair: Bool
  ) {
    self.id = id
    self.name = name
    self.detail = detail
    self.symbol = symbol
    self.dot = dot
    self.isDimmed = isDimmed
    self.canPair = canPair
  }
}
