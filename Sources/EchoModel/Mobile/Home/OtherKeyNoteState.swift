/// What a paired Mac's page says in its button's place while something answered at the Mac's address with another key:
/// why it may be, under the line that says it may not be the Mac paired, and the quiet button that goes on.
public struct OtherKeyNoteState: Equatable, Sendable {
  /// Why it may be, and when to pair again.
  public var detail: String
  /// "Pair Again…", which asks the Mac once more and, if the key still isn't the one paired, asks before it pairs.
  public var pairAgain: String

  /// Creates the note.
  public init(detail: String, pairAgain: String) {
    self.detail = detail
    self.pairAgain = pairAgain
  }
}
