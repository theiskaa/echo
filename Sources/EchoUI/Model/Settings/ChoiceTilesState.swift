/// A choice among a few, each drawn as a tile with its symbols over its name, the chosen one ringed, as iOS's own
/// Settings offers a look: Pointing's Automatically, Touch and Trackpad.
public struct ChoiceTilesState: Equatable, Sendable {
  /// One choice: its symbols, side by side on its tile, and its name under it.
  public struct Choice: Equatable, Sendable {
    /// The symbols.
    public var symbols: [String]
    /// The name: "Trackpad".
    public var title: String

    /// Creates the choice.
    public init(symbols: [String], title: String) {
      self.symbols = symbols
      self.title = title
    }
  }

  /// What VoiceOver calls the choice: "Pointing".
  public var title: String
  /// The choices, in their order.
  public var choices: [Choice]
  /// Which is chosen, by its place.
  public var chosen: Int

  /// Creates the tiles.
  public init(title: String, choices: [Choice], chosen: Int) {
    self.title = title
    self.choices = choices
    self.chosen = chosen
  }
}
