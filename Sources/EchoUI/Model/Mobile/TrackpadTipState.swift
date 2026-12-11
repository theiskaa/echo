/// The card that says, the first time the person controls a Mac in Trackpad mode, that the room around the picture is a
/// trackpad: its title and lines, a short note for where no card fits, and the button that puts it away for good.
public struct TrackpadTipState: Equatable, Sendable {
  /// "This is your trackpad".
  public var title: String
  /// What the trackpad does.
  public var words: String
  /// The short note over the picture, where the room around it has no space for the card.
  public var note: String
  /// "Got It".
  public var done: String

  /// Creates the state.
  public init(title: String, words: String, note: String, done: String) {
    self.title = title
    self.words = words
    self.note = note
    self.done = done
  }
}
