/// A send from the strip that may not have reached the Mac, shown apart from what is typed now.
public struct TypingStripAttempt: Equatable, Sendable {
  /// The text it sent, from its start, a line break or tab shown by its symbol.
  public var text: String
  /// "May not have reached Studio.", with "Return was asked for." when it was.
  public var detail: String

  /// Creates the attempt.
  public init(text: String, detail: String) {
    self.text = text
    self.detail = detail
  }
}
