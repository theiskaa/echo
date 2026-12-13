/// What the strip shows of what is typed: the text waiting to be sent, an input method's composition, and the note
/// under them. Pure.
nonisolated struct TypingShown: Equatable {
  /// Text waiting to be sent.
  var waiting = ""
  /// What an input method composes, not yet text.
  var composing = ""
  /// The part of the waiting text after the composition, in reading order; empty with none.
  var afterComposing = ""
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
    afterComposing = buffer.marked.map { buffer.text(in: $0.upperBound..<buffer.length) } ?? ""
    note = hold.note
  }

  /// Nothing typed.
  init() {}

  /// What keeps the waiting text from going as it shows, which the person edits away first.
  var problem: TextSending.Problem? {
    TextSending.problem(waiting)
  }

  /// The part of the waiting text before the composition, all of it with none.
  var beforeComposing: String {
    String(waiting.utf16.dropLast(afterComposing.utf16.count)) ?? waiting
  }

  /// Whether the strip shows: only while something typed waits here.
  var shows: Bool {
    !waiting.isEmpty || !composing.isEmpty
  }

  /// Whether Send sends now: text waits that goes whole, no word is still being chosen in it, and the picture isn't
  /// paused.
  var sends: Bool {
    !waiting.isEmpty && composing.isEmpty && problem == nil && note != .paused
  }
}
