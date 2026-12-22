/// What a paired Mac's page says in its button's place while something answered at the Mac's address with another key:
/// what happened, why it may be, and the quiet button that goes on.
public struct OtherKeyNoteState: Equatable, Sendable {
  /// "It answered with a different key".
  public var title: String
  /// Why it may be, and when to pair again.
  public var detail: String
  /// "Pair Again…", which asks the Mac once more and, if the key still isn't the one paired, asks before it pairs.
  public var pairAgain: String

  /// Creates the note.
  public init(title: String, detail: String, pairAgain: String) {
    self.title = title
    self.detail = detail
    self.pairAgain = pairAgain
  }
}
