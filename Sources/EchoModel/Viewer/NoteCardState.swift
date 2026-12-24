/// What a visit says for a moment on a card of its own: what happened, why, and what the person can do instead.
public struct NoteCardState: Hashable, Sendable {
  /// What happened, first: "Not pasted"; nil where the words say it all.
  public var title: String?
  /// Why, or the whole of it.
  public var words: String
  /// The button under the words: "Paste What Studio Copied"; nil for none.
  public var action: String?
  /// The ✕'s name; nil for a note that only goes by itself.
  public var close: String?

  /// Creates the state.
  public init(title: String? = nil, words: String, action: String? = nil, close: String? = nil) {
    self.title = title
    self.words = words
    self.action = action
    self.close = close
  }
}
