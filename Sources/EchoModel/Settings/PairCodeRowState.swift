/// The row that shows the code an iPhone or iPad scans to pair: in Settings, Setup and on the pair page.
public struct PairCodeRowState: Equatable, Sendable {
  /// Its symbol.
  public var symbol: String
  /// "Pair iPhone or iPad".
  public var title: String
  /// What the code is for.
  public var detail: String
  /// "Show Code".
  public var show: String
  /// Whether it can be pressed now: not while an update hands sharing over.
  public var isEnabled: Bool

  /// Creates the row.
  public init(symbol: String, title: String, detail: String, show: String, isEnabled: Bool = true) {
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.show = show
    self.isEnabled = isEnabled
  }
}
