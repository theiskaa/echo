/// What the person does on the typing row.
public enum TypingStripEvent: Equatable, Sendable {
  /// Insert, the ↑ circle: the text goes to the Mac, with no Return.
  case send
  /// Insert and Return, the ↩ circle: the text goes, then Return, which runs a command or sends a message.
  case sendAndReturn
  /// Discard: the text waiting in the field goes, sent nowhere.
  case discard
  /// The words in the field are tapped, at this letter counted from their start, so the word there is selected; nil
  /// past them, for the caret at their end.
  case tapped(at: Int?)
  /// A line kept apart is tapped, by its place: its text comes back to edit, and what is typed waits its turn.
  case editAttempt(Int)
  /// Send on words said and never sent, by their place: they go to the Mac, with no Return.
  case sendAttempt(Int)
  /// Discard on a line kept apart, by its place: it goes, sent nowhere.
  case discardAttempt(Int)
  /// Discard on what was typed over a paused picture: it goes, sent nowhere.
  case discardAhead
  /// Live or Line chosen: true for Line.
  case line(Bool)
}
