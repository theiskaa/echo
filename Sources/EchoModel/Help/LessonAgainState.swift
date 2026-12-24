/// The way to the trackpad's lesson again, under Trackpad's gestures in Help › Gestures: the row that asks for it, and
/// when it plays.
public struct LessonAgainState: Equatable, Sendable {
  /// "Play the Trackpad Lesson".
  public var again: String
  /// When it plays: the next time the person controls a Mac with the trackpad.
  public var footnote: String

  /// Creates the state.
  public init(again: String, footnote: String) {
    self.again = again
    self.footnote = footnote
  }
}
