/// The strip over the keys row while this device holds typed text: what waits to be sent, an input method's
/// composition after it, the note under them, and the strip's buttons.
public struct TypingStripState: Equatable, Sendable {
  /// The text waiting to be sent, or of it, the part before an input method's composition.
  public var waiting: String
  /// What an input method composes, not yet text, after it.
  public var composing: String
  /// The part of the waiting text after the composition, which reads after it; empty with none.
  public var after: String
  /// "The picture is paused. What you type waits here.", or that text may not have reached the Mac; nil for none.
  public var note: String?
  /// "Send".
  public var send: String
  /// "Send and Return", which VoiceOver reads for the button with the return glyph.
  public var sendAndReturn: String
  /// "Clear".
  public var clear: String
  /// Whether Send and Send and Return send now: text waits and the picture isn't paused.
  public var canSend: Bool

  /// Creates the state.
  public init(
    waiting: String,
    composing: String,
    after: String = "",
    note: String?,
    send: String,
    sendAndReturn: String,
    clear: String,
    canSend: Bool
  ) {
    self.waiting = waiting
    self.composing = composing
    self.after = after
    self.note = note
    self.send = send
    self.sendAndReturn = sendAndReturn
    self.clear = clear
    self.canSend = canSend
  }
}
