/// The hint "⌘ Esc takes control", with the control shortcut the person chose, shown as a visit's picture first
/// arrives, and again while the picture has the screen: as it takes the screen, as control is given back, and on a
/// click or a key while watching. Said to a finger, it has no key: "Tap Control to use Studio".
public struct ControlHintState: Equatable, Sendable {
  /// The control shortcut, as a key cap writes it: "⌘ Esc"; nil for none, as said to a finger.
  public var keys: String?
  /// "takes control".
  public var words: String
  /// Which visit it is shown for: a new one shows it again.
  public var visit: Int
  /// Bumped to show it again in the same visit.
  public var plays: Int

  /// Creates the hint.
  public init(keys: String?, words: String, visit: Int, plays: Int = 0) {
    self.keys = keys
    self.words = words
    self.visit = visit
    self.plays = plays
  }
}
