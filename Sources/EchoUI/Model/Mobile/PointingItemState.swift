/// The View menu's item that switches how fingers point on this Mac from now on, while the person controls it.
public struct PointingItemState: Equatable, Sendable {
  /// "Use Trackpad" or "Use Touch".
  public var title: String
  /// The symbol of the way to point it switches to.
  public var symbol: String

  /// Creates the state.
  public init(title: String, symbol: String) {
    self.title = title
    self.symbol = symbol
  }
}
