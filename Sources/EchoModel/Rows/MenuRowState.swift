/// A row with a menu of choices at its end.
public struct MenuRowState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// The choices, in their order.
  public var choices: [String]
  /// Which is chosen, by its place.
  public var chosen: Int
  /// Its symbol, in its tile; nil where the row has none of its own.
  public var symbol: String?
  /// The line under its title; nil for none.
  public var detail: String?
  /// Its icon's colour, where its tile is an icon of its own; nil for the look's tile.
  public var tint: RowTint?

  /// Creates the row.
  public init(
    title: String,
    choices: [String],
    chosen: Int,
    symbol: String? = nil,
    detail: String? = nil,
    tint: RowTint? = nil
  ) {
    self.title = title
    self.choices = choices
    self.chosen = chosen
    self.symbol = symbol
    self.detail = detail
    self.tint = tint
  }

  /// The chosen one, as the row shows it; empty where the place has no choice.
  package var chosenTitle: String {
    choices.indices.contains(chosen) ? choices[chosen] : ""
  }
}
