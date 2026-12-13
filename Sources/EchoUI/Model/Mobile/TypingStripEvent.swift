/// What the person does on the strip of typed text.
public enum TypingStripEvent: Equatable, Sendable {
  /// Send, or Insert: the text goes to the Mac, with no Return.
  case send
  /// Send and Return, or Insert and Return: the text goes, then Return, which runs a command or sends a message.
  case sendAndReturn
  /// Clear: the text goes, sent nowhere.
  case clear
  /// Edit on a send that may not have reached the Mac, by its place, oldest first: its text comes back to send again.
  case editAttempt(Int)
  /// Discard on a send that may not have reached the Mac, by its place, oldest first: it goes, sent nowhere.
  case discardAttempt(Int)
  /// Live or Line chosen: true for Line.
  case line(Bool)
}
