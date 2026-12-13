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
  /// Whether the Mac's field is a password field, where nothing waiting shows or goes.
  var secret = false
  /// The sends that may not have reached the Mac, oldest first.
  var attempts: [HeldText.Attempt] = []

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
    secret = buffer.secret
    attempts = hold.attempts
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

  /// Whether the strip shows: only while something typed waits here, or a send may not have reached the Mac.
  var shows: Bool {
    drafts || !attempts.isEmpty
  }

  /// Whether something typed waits here: text, or a word being chosen.
  var drafts: Bool {
    !waiting.isEmpty || !composing.isEmpty
  }

  /// Whether an uncertain send's text can come back to edit: nothing else waits, and no password field takes it.
  var edits: Bool {
    !drafts && !secret
  }

  /// Whether Send sends now: text waits that goes whole, no word is still being chosen in it, the picture isn't
  /// paused, and the Mac's field isn't a password field.
  var sends: Bool {
    !waiting.isEmpty && composing.isEmpty && problem == nil && note != .paused && !secret
  }
}
