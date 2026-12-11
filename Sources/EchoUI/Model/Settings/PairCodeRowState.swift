/// Sharing's row that shows the code an iPhone or iPad scans to pair.
public struct PairCodeRowState: Equatable, Sendable {
  /// Its symbol.
  public var symbol: String
  /// "Pair iPhone or iPad".
  public var title: String
  /// What the code is for.
  public var detail: String
  /// "Show Code".
  public var show: String

  /// Creates the row.
  public init(symbol: String, title: String, detail: String, show: String) {
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.show = show
  }
}
