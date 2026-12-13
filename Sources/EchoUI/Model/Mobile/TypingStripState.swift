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
  /// "Send", or in Line "Insert", which puts the text in with no Return.
  public var send: String
  /// "Send and Return", which VoiceOver reads for the button with the return glyph; in Line "Insert and Return", shown
  /// in words.
  public var sendAndReturn: String
  /// "Clear".
  public var clear: String
  /// Whether Send and Send and Return send now: text waits and the picture isn't paused.
  public var canSend: Bool
  /// The sends that may not have reached the Mac, oldest first, each to look at, edit again or discard.
  public var attempts: [TypingStripAttempt]
  /// "Edit", which brings an attempt's text back to send again, without its Return.
  public var edit: String
  /// "Discard", which lets an attempt go.
  public var discard: String
  /// Whether Edit brings an attempt back now: nothing else is typed.
  public var canEdit: Bool
  /// Live or Line, while the keyboard is up; nil while it isn't.
  public var modes: TypingStripModes?
  /// What the line says while nothing is written in it, as "Write a line for Studio"; empty outside Line.
  public var placeholder: String

  /// Whether the line of what is typed now shows: text waits, a word is being chosen, a note says why none does, or
  /// Line is on.
  public var showsTyped: Bool {
    !waiting.isEmpty || !composing.isEmpty || !after.isEmpty || note != nil || line
  }

  /// Whether Line is on, whose buttons say Insert and Insert and Return in words.
  public var line: Bool {
    modes?.lineOn == true
  }

  /// Creates the state.
  public init(
    waiting: String,
    composing: String,
    after: String = "",
    note: String?,
    send: String,
    sendAndReturn: String,
    clear: String,
    canSend: Bool,
    attempts: [TypingStripAttempt] = [],
    edit: String = "",
    discard: String = "",
    canEdit: Bool = false,
    modes: TypingStripModes? = nil,
    placeholder: String = ""
  ) {
    self.waiting = waiting
    self.composing = composing
    self.after = after
    self.note = note
    self.send = send
    self.sendAndReturn = sendAndReturn
    self.clear = clear
    self.canSend = canSend
    self.attempts = attempts
    self.edit = edit
    self.discard = discard
    self.canEdit = canEdit
    self.modes = modes
    self.placeholder = placeholder
  }
}
