import EchoWire

/// All an input keeps of what is typed and dictated: the keyboard's text, what of it waits, and what of a dictation is
/// dropped. What changes more than one of them does it here, so none is left behind. Pure.
nonisolated struct TypingState {
  /// The text the on-screen keyboard reads and writes.
  var buffer = TypingBuffer()
  /// When typed text waits rather than going, which the text follows.
  var hold = HeldText() {
    didSet {
      buffer.holds = hold.holds
      buffer.dictates = hold.dictating
    }
  }
  /// Whether the keyboard's last Delete took the last of the text waiting here, so a held Delete stops there and goes
  /// on into the Mac's field, which that text may not have been typed for, only as a new press.
  private(set) var emptiedWaiting = false
  // Whether words the keyboard's dictation still gives are dropped, as control stopped, Line began or another line came
  // into the field while the person dictated: until that dictation ends.
  private var dropsDictation = false
  // Whether the Mac's replies came late as the visit was last drawn, after a silence just over a second.
  private var repliedLate = false

  /// Nothing typed.
  init() {}

  /// Whether what the keyboard writes now is of a dictation that is dropped.
  var dropsWords: Bool {
    dropsDictation && hold.dictating
  }

  /// Whether nothing waits here and nothing is being composed.
  var isEmpty: Bool {
    buffer.unsent.isEmpty && buffer.marked == nil
  }

  /// What is still being dictated is dropped, as where it goes, or the line it was for, is gone.
  mutating func dropDictation() {
    dropsDictation = hold.dictating
  }

  /// Live or Line was picked: iOS would give the line all of a sentence whose beginning went already.
  mutating func lineChanged() {
    dropsDictation = dropsDictation || hold.line && buffer.dictated != nil
  }

  /// No more words come of the last dictation.
  mutating func dictationEnded() {
    hold.dictating = false
    dropsDictation = false
  }

  /// The keyboard's Delete was carried out here.
  ///
  /// - Parameter waited: Whether text waited here before it.
  mutating func deleted(waited: Bool) {
    emptiedWaiting = waited && buffer.unsent.isEmpty
  }

  /// The visit was drawn, with the Mac's replies late or not.
  ///
  /// - Parameter late: Whether they are.
  /// - Returns: Whether a silence just over a second ended with it.
  mutating func replies(late: Bool) -> Bool {
    defer { repliedLate = late }
    return repliedLate && !late
  }

  /// What waits goes, as Send asks.
  ///
  /// - Parameters:
  ///   - returned: Whether Return follows it.
  ///   - time: Now.
  /// - Returns: The text to send.
  mutating func take(returned: Bool, at time: Duration) -> String {
    let text = buffer.take()
    hold.sent(text, returned: returned, at: time)
    if buffer.unsent.isEmpty {
      hold.cleared()
    }
    return text
  }

  /// What waits is let go, as the strip's Clear asks.
  ///
  /// - Parameter time: Now.
  mutating func discard(at time: Duration) {
    buffer.clear()
    hold.discarded(at: time)
  }

  /// What was typed in Live over the paused picture is let go.
  mutating func discardAhead() {
    hold.discardAhead()
    _ = buffer.forgetTail()
  }

  /// A line kept apart is let go.
  ///
  /// - Parameter index: Which, oldest first.
  mutating func dropAttempt(_ index: Int) {
    hold.dropAttempt(index)
    _ = buffer.forgetTail()
  }

  /// The field was sent or discarded: the line that waited its turn is back in it. What is still being dictated was for
  /// the one before, and never goes into it.
  ///
  /// - Parameter time: Now.
  mutating func bringNext(at time: Duration) {
    guard buffer.unsent.isEmpty, !buffer.secret, let next = hold.bringNext(at: time) else {
      return
    }
    putBack(next)
  }

  /// A line kept apart comes back to edit, and what is being written makes way for it.
  ///
  /// - Parameter index: Which, oldest first.
  mutating func edit(_ index: Int) {
    if !buffer.unsent.isEmpty {
      hold.putAside(buffer.unsent)
      buffer.clear()
    }
    guard let attempt = hold.bring(index) else {
      return
    }
    _ = buffer.forgetTail()
    putBack(attempt)
  }

  /// What the person said waits here for them to fix, a word of it selected.
  ///
  /// - Parameters:
  ///   - text: What they said.
  ///   - word: The word, in units of the text; nil for the caret at its end.
  mutating func fix(_ text: String, selecting word: Range<Int>?) {
    hold.said = true
    buffer.putBack(text)
    select(word)
  }

  /// Selects a word of what waits here.
  ///
  /// - Parameter word: The word, in units of what waits; nil for the caret at its end.
  mutating func select(_ word: Range<Int>?) {
    let start = buffer.length - buffer.unsent.utf16.count
    let end = buffer.length..<buffer.length
    buffer.select(word.map { ($0.lowerBound + start)..<($0.upperBound + start) } ?? end)
  }

  private mutating func putBack(_ attempt: HeldText.Attempt) {
    buffer.putBack(attempt.text)
    dropDictation()
  }

  /// Text typed in Live that can't go as it is never waits in the field: it is kept apart.
  mutating func refuse() {
    hold.refuse(buffer.waiting)
    buffer.clear()
  }

  /// The word whose place on the Mac may have changed was chosen, or is composed no more: it is kept apart.
  ///
  /// - Parameter sent: What of it would go.
  mutating func wordChosen(_ sent: [TypingBuffer.Sent]) {
    hold.wordChosen(sent + [.text(buffer.unsent)])
    buffer.clear()
    _ = buffer.forgetTail()
  }

  /// Once nothing waits and nothing is being composed, no text is left to go where the Mac's focus may have moved, nor
  /// any that was said: the strip's note goes, and what is typed next goes as typed.
  mutating func forgetMoveOnceEmpty() {
    if hold.moved || hold.wordMoved || hold.said, isEmpty {
      hold.cleared()
    }
  }

  /// The visit ended: nothing typed waits for it.
  mutating func end() {
    hold = HeldText()
    buffer = TypingBuffer()
    emptiedWaiting = false
  }
}
