/// The typing row over the keys row while this device holds typed text, or the keyboard is up: Live · Line, or Discard
/// for words waiting outside Line, then the field with what waits, an input method's composition after it and the
/// caret, and Insert and Insert and Return as two circles in the field; above it, the sends that may not have reached
/// the Mac and the note.
public struct TypingStripState: Equatable, Sendable {
  /// The text waiting to be sent, or of it, the part before an input method's composition.
  public var waiting: String
  /// What an input method composes, not yet text, after it.
  public var composing: String
  /// The part of the waiting text after the composition, which reads after it; empty with none.
  public var after: String
  /// "The picture is paused. What you type waits here.", or that text may not have reached the Mac; nil for none.
  public var note: String?
  /// "Insert", which VoiceOver reads for the ↑ circle: the text goes in on the Mac with no Return.
  public var send: String
  /// "Insert and Return", which VoiceOver reads for the ↩ circle.
  public var sendAndReturn: String
  /// Whether Insert and Insert and Return send now: text waits and the picture isn't paused.
  public var canSend: Bool
  /// The sends that may not have reached the Mac, oldest first, each to look at, edit again or discard.
  public var attempts: [TypingStripAttempt]
  /// "Edit", which brings an attempt's text back to send again, without its Return.
  public var edit: String
  /// "Discard", which lets an attempt go, or what waits in the field, sent nowhere.
  public var discard: String
  /// Whether Edit brings an attempt back now: nothing else is typed.
  public var canEdit: Bool
  /// Live or Line, while the keyboard is up; nil while it isn't.
  public var modes: TypingStripModes?
  /// What the line says while nothing is written in it, as "Line for Studio"; empty outside Line.
  public var placeholder: String
  /// Where the caret stands, in characters into the field's text (``waiting`` before the composition, ``composing``,
  /// then ``after``), while the keyboard writes into it; nil while it doesn't.
  public var caret: Int?
  /// Whether the row hides what is typed while keeping its room, as the scene went to the background, so the snapshot
  /// the system keeps of the app never holds it.
  public var veiled = false

  /// Whether anything waits in the field: text, or a word being chosen.
  public var hasText: Bool {
    !waiting.isEmpty || !composing.isEmpty || !after.isEmpty
  }

  /// Whether the field shows: in Line, or while text waits.
  public var showsField: Bool {
    line || hasText
  }

  /// Whether Live · Line leads the row: while the keyboard is up, in Line, or in Live with nothing waiting.
  public var leadsWithSwitch: Bool {
    modes != nil && (line || !hasText)
  }

  /// Whether Discard leads the row in the switch's place: text waits outside Line, as spoken words do.
  public var leadsWithDiscard: Bool {
    !line && hasText
  }

  /// Whether the row shows: a field or the switch. A note alone shows without it.
  public var showsRow: Bool {
    showsField || leadsWithSwitch
  }

  /// Whether what is typed now shows: text waits, a word is being chosen, a note says why none does, or Line is on.
  public var showsTyped: Bool {
    hasText || note != nil || line
  }

  /// Whether Line is on, where the field writes a line to insert.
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
    canSend: Bool,
    attempts: [TypingStripAttempt] = [],
    edit: String = "",
    discard: String = "",
    canEdit: Bool = false,
    modes: TypingStripModes? = nil,
    placeholder: String = "",
    caret: Int? = nil
  ) {
    self.waiting = waiting
    self.composing = composing
    self.after = after
    self.note = note
    self.send = send
    self.sendAndReturn = sendAndReturn
    self.canSend = canSend
    self.attempts = attempts
    self.edit = edit
    self.discard = discard
    self.canEdit = canEdit
    self.modes = modes
    self.placeholder = placeholder
    self.caret = caret
  }
}
