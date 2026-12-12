/// Help › Gestures on iOS: each gesture on the Mac's picture, a line each with its motion and what it does, then what
/// the glass doesn't do and the ways round it.
public struct GestureListState: Equatable, Sendable {
  /// One gesture: a symbol for its motion, and its words, "Tap to click".
  public struct Line: Equatable, Sendable {
    /// The symbol.
    public var symbol: String
    /// The words.
    public var words: String

    /// Creates the line.
    public init(symbol: String, words: String) {
      self.symbol = symbol
      self.words = words
    }
  }

  /// "Gestures".
  public var title: String
  /// "Done".
  public var done: String
  /// Each gesture, in the order a person learns them.
  public var lines: [Line]
  /// What the glass doesn't do, and the ways round it.
  public var notes: [String]
  /// The way to the trackpad's lesson again.
  public var lesson: LessonAgainState

  /// Creates the list.
  public init(title: String, done: String, lines: [Line], notes: [String], lesson: LessonAgainState) {
    self.title = title
    self.done = done
    self.lines = lines
    self.notes = notes
    self.lesson = lesson
  }
}
