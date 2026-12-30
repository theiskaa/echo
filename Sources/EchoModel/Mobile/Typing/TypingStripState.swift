/// The typing row over the keys row while this device holds typed text, or the keyboard is up: Live · Line
/// while nothing is written, then the field with Discard, what waits, an input method's composition after it and the
/// caret, and Insert and Insert and Return as two circles; above it, the sends that may not have reached
/// the Mac, what was typed over a paused picture, and the note.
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
  /// The sends that may not have reached the Mac, then the text that can't go as it is, then the lines that wait their
  /// turn, each to bring back or discard.
  public var attempts: [TypingStripAttempt]
  /// What was typed in Live over a paused picture, under "Not sent yet", which goes by itself as the picture is back,
  /// to discard before then; nil for none.
  public var ahead: TypingStripAttempt?
  /// "Brings it back to edit.", what VoiceOver says a tap on one of the sends does.
  public var bringsBack: String
  /// "Discard", which lets an attempt go, or what waits in the field, sent nowhere.
  public var discard: String
  /// Live or Line, while the keyboard is up; nil while it isn't.
  public var modes: TypingStripModes?
  /// What the line says while nothing is written in it, as "Line for Studio"; empty outside Line.
  public var placeholder: String
  /// Where the caret stands, in characters into the field's text (``waiting`` before the composition, ``composing``,
  /// then ``after``), while the keyboard writes into it; nil while it doesn't.
  public var caret: Int?
  /// What of the field's text is selected, in characters as ``caret``, which isn't drawn then; nil for nothing.
  public var selected: Range<Int>?
  /// Whether the text was said and waits for a word to be fixed, so ✓ sends it, as while the person talked.
  public var said: Bool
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

  /// Whether Live · Line leads the row: while the keyboard is up and nothing is written, as it can't change under
  /// words.
  public var leadsWithSwitch: Bool {
    modes != nil && !hasText
  }

  /// Whether anything shows above the row: a line kept apart, what was typed over a paused picture, or the note.
  public var showsNotes: Bool {
    !attempts.isEmpty || ahead != nil || note != nil
  }

  /// What VoiceOver says as it comes, as nothing else would draw it there: the note, or with none what is said over the
  /// lines kept apart.
  public var announced: String? {
    note ?? ahead?.heading ?? attempts.first?.heading
  }

  /// Whether the row shows: a field or the switch. A note alone shows without it.
  public var showsRow: Bool {
    showsField || leadsWithSwitch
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
    ahead: TypingStripAttempt? = nil,
    bringsBack: String = "",
    discard: String = "",
    modes: TypingStripModes? = nil,
    placeholder: String = "",
    caret: Int? = nil,
    selected: Range<Int>? = nil,
    said: Bool = false
  ) {
    self.waiting = waiting
    self.composing = composing
    self.after = after
    self.note = note
    self.send = send
    self.sendAndReturn = sendAndReturn
    self.canSend = canSend
    self.attempts = attempts
    self.ahead = ahead
    self.bringsBack = bringsBack
    self.discard = discard
    self.modes = modes
    self.placeholder = placeholder
    self.caret = caret
    self.selected = selected
    self.said = said
  }
}
