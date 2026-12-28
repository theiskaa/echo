/// A row with a switch.
public struct SwitchRowState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// What it is for, or where it stands.
  public var detail: String?
  /// Whether it is on.
  public var isOn: Bool
  /// Its symbol, in its tile; nil where the row has none of its own.
  public var symbol: String?
  /// Its icon's colour, where its tile is an icon of its own; nil for the look's tile.
  public var tint: RowTint?
  /// Whether its switch may be changed now.
  public var isEnabled: Bool

  /// Creates the row.
  public init(
    title: String,
    detail: String?,
    isOn: Bool,
    symbol: String? = nil,
    tint: RowTint? = nil,
    isEnabled: Bool = true
  ) {
    self.title = title
    self.detail = detail
    self.isOn = isOn
    self.symbol = symbol
    self.tint = tint
    self.isEnabled = isEnabled
  }
}
