/// What the person does on the strip of typed text.
public enum TypingStripEvent: Equatable, Sendable {
  /// Send: the text goes to the Mac.
  case send
  /// Send and Return: the text goes, then Return, which runs a command or sends a message.
  case sendAndReturn
  /// Clear: the text goes, sent nowhere.
  case clear
}
