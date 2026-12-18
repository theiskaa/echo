/// What the person does on the typing row.
public enum TypingStripEvent: Equatable, Sendable {
  /// Insert, the ↑ circle: the text goes to the Mac, with no Return.
  case send
  /// Insert and Return, the ↩ circle: the text goes, then Return, which runs a command or sends a message.
  case sendAndReturn
  /// Discard: the text waiting in the field goes, sent nowhere.
  case discard
  /// Edit on a send that may not have reached the Mac, by its place, oldest first: its text comes back to send again.
  case editAttempt(Int)
  /// Discard on a send that may not have reached the Mac, by its place, oldest first: it goes, sent nowhere.
  case discardAttempt(Int)
  /// Live or Line chosen: true for Line.
  case line(Bool)
}
