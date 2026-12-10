/// A row with a menu of choices at its end.
public struct MenuRowState: Equatable, Sendable {
  /// Its title.
  public var title: String
  /// The choices, in their order.
  public var choices: [String]
  /// Which is chosen, by its place.
  public var chosen: Int

  /// Creates the row.
  public init(title: String, choices: [String], chosen: Int) {
    self.title = title
    self.choices = choices
    self.chosen = chosen
  }

  /// The chosen one, as the row shows it; empty where the place has no choice.
  public var chosenTitle: String {
    choices.indices.contains(chosen) ? choices[chosen] : ""
  }
}
