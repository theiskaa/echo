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
  /// Whether the person writes a line here, in Line.
  var line = false
  /// Whether Echo's keyboard is up while controlling, when Live · Line shows.
  var keyboardUp = false
  /// Where the keyboard's caret stands in what waits here, in characters, composition included; nil for its end.
  var caret: Int?

  /// What the strip shows of `buffer` and `hold`.
  ///
  /// - Parameters:
  ///   - buffer: The text the keyboard reads and writes.
  ///   - hold: When text waits.
  ///   - keyboardUp: Whether Echo's keyboard is up while controlling.
  init(_ buffer: TypingBuffer, _ hold: HeldText, keyboardUp: Bool = false) {
    waiting = buffer.waiting
    composing = buffer.marked.map(buffer.text(in:)) ?? ""
    afterComposing = buffer.marked.map { buffer.text(in: $0.upperBound..<buffer.length) } ?? ""
    note = hold.note
    secret = buffer.secret
    attempts = hold.attempts
    line = hold.line
    self.keyboardUp = keyboardUp
    caret = Self.caret(buffer)
  }

  /// Nothing typed.
  init() {}

  // The caret in what waits here, in characters: the selection's end, less the tail before it, inside what waits.
  private static func caret(_ buffer: TypingBuffer) -> Int {
    let unsent = buffer.unsent
    let units = min(max(buffer.selection.upperBound - buffer.tail.utf16.count, .zero), unsent.utf16.count)
    let index = unsent.utf16.index(unsent.utf16.startIndex, offsetBy: units)
    return unsent[..<index].count
  }

  /// What keeps the waiting text from going as it shows, which the person edits away first.
  var problem: TextSending.Problem? {
    TextSending.problem(waiting)
  }

  /// The part of the waiting text before the composition, all of it with none.
  var beforeComposing: String {
    String(waiting.utf16.dropLast(afterComposing.utf16.count)) ?? waiting
  }

  /// Whether the strip shows: while something typed waits here, a send may not have reached the Mac, or Echo's
  /// keyboard is up, with Live · Line.
  var shows: Bool {
    drafts || !attempts.isEmpty || keyboardUp
  }

  /// Whether something typed waits here: text, or a word being chosen.
  var drafts: Bool {
    !waiting.isEmpty || !composing.isEmpty
  }

  /// Whether Line can be left now, as Live · Line's switch can: Line is on and nothing typed waits in it.
  var leavesLine: Bool {
    line && !drafts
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
