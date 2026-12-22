/// A row in Setup: what it is about, and at its end a tick once it is done or the button that does something.
public struct SetupRowState: Equatable, Sendable, Identifiable {
  /// What a row ends in.
  public enum End: Equatable, Sendable {
    /// Nothing: there is nothing to do about it here.
    case nothing
    /// A tick, and a word after it, such as "On", if any.
    case done(String?)
    /// A button.
    case action(RowAction)
  }

  /// Its identity, the same as its words change.
  public var id: String
  /// Its symbol.
  public var symbol: String
  /// Its title.
  public var title: String
  /// What it is for, or where it stands.
  public var detail: String
  /// What it ends in.
  public var end: End

  /// Creates the row.
  public init(id: String, symbol: String, title: String, detail: String, end: End) {
    self.id = id
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.end = end
  }
}
