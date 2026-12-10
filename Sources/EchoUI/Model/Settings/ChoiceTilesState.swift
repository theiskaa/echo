/// A choice among a few, each drawn as a tile with a small scene over its name, the chosen one ringed, as iOS's own
/// Settings offers a look: Pointing's Automatically, Touch and Trackpad.
public struct ChoiceTilesState: Equatable, Sendable {
  /// A way to point on the Mac's screen, as a tile's scene draws it.
  public enum Way: Equatable, Sendable {
    /// A finger on the screen, tapping it.
    case touch
    /// The pointer on the screen, and under the screen the trackpad that moves it.
    case trackpad

    /// The symbol on the screen.
    public var symbol: String {
      switch self {
      case .touch: "hand.tap"
      case .trackpad: "cursorarrow"
      }
    }
  }

  /// One choice: the ways to point its tile's scene draws, and its name under it.
  public struct Choice: Equatable, Sendable {
    /// The ways, side by side on the scene's screen.
    public var ways: [Way]
    /// The name: "Trackpad".
    public var title: String

    /// Creates the choice.
    public init(ways: [Way], title: String) {
      self.ways = ways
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
