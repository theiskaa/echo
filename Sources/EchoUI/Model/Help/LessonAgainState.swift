/// The way to the trackpad's lesson again, in Help › Gestures and Settings › Touch: its group's title, the button that
/// asks for it, and when it plays.
public struct LessonAgainState: Equatable, Sendable {
  /// "Trackpad Lesson".
  public var title: String
  /// "Show Me Again".
  public var again: String
  /// When it plays: the next time the person controls a Mac with the trackpad.
  public var footnote: String

  /// Creates the state.
  public init(title: String, again: String, footnote: String) {
    self.title = title
    self.again = again
    self.footnote = footnote
  }
}
