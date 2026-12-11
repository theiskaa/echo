/// What the strip shows of what is typed: the text waiting to be sent, an input method's composition, and the note
/// under them. Pure.
nonisolated struct TypingShown: Equatable {
  /// Text waiting to be sent.
  var waiting = ""
  /// What an input method composes, not yet text.
  var composing = ""
  /// What the strip says under its text.
  var note: HeldText.Note?

  /// What the strip shows of `buffer` and `hold`.
  ///
  /// - Parameters:
  ///   - buffer: The text the keyboard reads and writes.
  ///   - hold: When text waits.
  init(_ buffer: TypingBuffer, _ hold: HeldText) {
    waiting = buffer.waiting
    composing = buffer.marked.map(buffer.text(in:)) ?? ""
    note = hold.note
  }

  /// Nothing typed.
  init() {}

  /// Whether the strip shows: only while something typed waits here.
  var shows: Bool {
    !waiting.isEmpty || !composing.isEmpty
  }

  /// Whether Send sends now: text waits, and the picture isn't paused.
  var sends: Bool {
    !waiting.isEmpty && note != .paused
  }
}
