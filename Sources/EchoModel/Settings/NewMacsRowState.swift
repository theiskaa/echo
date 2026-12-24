/// The row choosing what a new device may do, as the prompt first offers it: watch and control, or only watch.
public struct NewMacsRowState: Equatable, Sendable {
  /// "New devices can".
  public var title: String
  /// That each new device still asks.
  public var detail: String
  /// Its symbol.
  public var symbol: String
  /// "Watch and control".
  public var watchAndControl: String
  /// "Only watch".
  public var onlyWatch: String
  /// Whether a new device may control, as the prompt starts.
  public var control: Bool
  /// Its tile's colour where it has one of its own; nil for the quiet grey.
  public var tint: RowTint?

  /// Creates the row.
  public init(
    title: String,
    detail: String,
    symbol: String,
    watchAndControl: String,
    onlyWatch: String,
    control: Bool,
    tint: RowTint? = nil
  ) {
    self.title = title
    self.detail = detail
    self.symbol = symbol
    self.watchAndControl = watchAndControl
    self.onlyWatch = onlyWatch
    self.control = control
    self.tint = tint
  }
}
