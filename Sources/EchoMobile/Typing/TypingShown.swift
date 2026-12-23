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
  /// Whether the picture is paused, so nothing sends.
  var paused = false
  /// What was typed in Live over a picture paused for long, which goes by itself as the picture is back; nil for none.
  var ahead: HeldText.Attempt?
  /// Whether the Mac's field is a password field, where nothing waiting shows or goes.
  var secret = false
  /// Whether a pause kept some of what was typed into that field from it.
  var passwordCut = false
  /// The lines kept apart.
  var attempts: [HeldText.Attempt] = []
  /// Whether the person writes a line here, in Line.
  var line = false
  /// Whether Echo's keyboard is up while controlling, or over a pause control comes back from, when Live · Line shows.
  var keyboardUp = false
  /// Where the keyboard's caret stands in what waits here, in characters, composition included; nil for its end.
  var caret: Int?

  /// What the strip shows of `buffer` and `hold`. A short pause says nothing on it, as what is typed in Live over it
  /// goes a moment later by itself.
  ///
  /// - Parameters:
  ///   - buffer: The text the keyboard reads and writes.
  ///   - hold: When text waits.
  ///   - keyboardUp: Whether Echo's keyboard is up while controlling, or over a pause control comes back from.
  ///   - pauseShows: Whether the picture has been paused for long enough to say so.
  init(_ buffer: TypingBuffer, _ hold: HeldText, keyboardUp: Bool = false, pauseShows: Bool = false) {
    let saysPaused = hold.paused && pauseShows
    waiting = buffer.waiting
    composing = buffer.marked.map(buffer.text(in:)) ?? ""
    afterComposing = buffer.marked.map { buffer.text(in: $0.upperBound..<buffer.length) } ?? ""
    note = saysPaused && (hold.line || !buffer.unsent.isEmpty) ? .paused : hold.moved ? .moved : nil
    paused = hold.paused
    ahead = saysPaused ? hold.ahead : nil
    secret = buffer.secret
    passwordCut = buffer.secret && hold.passwordCut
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

  /// Whether the strip shows: while it holds something, or Echo's keyboard is up, with Live · Line.
  var shows: Bool {
    holds || keyboardUp
  }

  /// Whether the strip holds something typed: what waits, a line kept apart, or what was typed over a paused picture;
  /// or says that only part of a password went.
  var holds: Bool {
    drafts || !attempts.isEmpty || ahead != nil || passwordCut
  }

  /// Whether something typed waits here: text, or a word being chosen.
  var drafts: Bool {
    !waiting.isEmpty || !composing.isEmpty
  }

  /// Whether Line can be left now, as Live · Line's switch can: Line is on and nothing typed waits in it.
  var leavesLine: Bool {
    line && !drafts
  }

  /// Whether Send sends now: text waits that goes whole, no word is still being chosen in it, the picture isn't
  /// paused, and the Mac's field isn't a password field.
  var sends: Bool {
    !waiting.isEmpty && composing.isEmpty && problem == nil && !paused && !secret
  }
}
