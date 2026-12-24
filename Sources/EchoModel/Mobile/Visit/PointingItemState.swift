/// How fingers point on this Mac from now on, while the person controls it: the item that switches to the other way, as
/// the menu bar and the command palette have it, and the two ways to choose from, as the bar's menu has them.
public struct PointingItemState: Equatable, Sendable {
  /// One way to point, among the choices.
  public struct Way: Equatable, Sendable {
    /// "Trackpad" or "Touch".
    public var title: String
    /// Its symbol.
    public var symbol: String

    /// Creates the way.
    public init(title: String, symbol: String) {
      self.title = title
      self.symbol = symbol
    }
  }

  /// "Use Trackpad" or "Use Touch", the way fingers don't point now.
  public var title: String
  /// "Point With", the menu of the two ways.
  public var menu: String
  /// One finger moves a pointer: "Trackpad".
  public var trackpad: Way
  /// A tap clicks where it lands: "Touch".
  public var touch: Way
  /// Whether fingers point as on a trackpad now.
  public var isTrackpad: Bool

  /// The way fingers point now.
  public var now: Way {
    isTrackpad ? trackpad : touch
  }
  /// The symbol of the way to point it switches to.
  public var symbol: String {
    isTrackpad ? touch.symbol : trackpad.symbol
  }

  /// Creates the state.
  public init(title: String, menu: String, trackpad: Way, touch: Way, isTrackpad: Bool) {
    self.title = title
    self.menu = menu
    self.trackpad = trackpad
    self.touch = touch
    self.isTrackpad = isTrackpad
  }
}
