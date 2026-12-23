/// When typed text waits in the strip rather than going: while the person dictates or writes a line in Line, and once
/// where it goes may have changed. What is typed in Live over a paused picture goes by itself as the picture is back,
/// unless where it goes may have changed meanwhile: the Mac's focus moved, the visit began again on a new link, or a
/// click or a shortcut went just before the pause, which may not have arrived. Then it is kept apart with what went
/// just before the pause, to look at, edit again or discard; none of it ever goes again by itself, and what is typed
/// next goes as typed. So is a word an input method composes in Live as that happens, once it is chosen, and text typed
/// in Live that can't go as it is, as with a line break inside: in Live nothing typed waits in the field. The line
/// being written as one comes back to edit waits among them for its turn, and is back once that one is sent or
/// discarded. A pause never empties the strip; only Clear, a discard and the end of the visit do, and nothing of it is
/// kept on disk. Pure.
nonisolated struct HeldText {
  /// What the strip says under its text.
  enum Note: Equatable {
    /// The picture is paused, so what is typed waits.
    case paused
    /// Where the text goes on the Mac may have changed since it was typed.
    case moved
  }

  /// A line kept apart from the field.
  struct Attempt: Equatable {
    /// Why it is kept apart, in the order the strip shows them.
    enum Reason: CaseIterable {
      /// Sent from the strip or typed in Live, it may not have reached the Mac.
      case uncertain
      /// Typed in Live and never sent, as it would press a key partway or lose a character (``TextSending/Problem``).
      case refused
      /// Written here and never sent, it made way for one that came back to edit, and comes back after it.
      case waits
    }

    /// Its text.
    var text: String
    /// Whether Return was asked for after it.
    var returned: Bool
    /// Why it is kept apart.
    var reason = Reason.uncertain
  }

  /// How long before a pause is seen what went may still have been lost there: a pause is seen a second to a second and
  /// a quarter after the last reply, and a slow link takes a quarter of a second more. Worked out so, not measured.
  static let late = Duration.milliseconds(1500)

  /// How long after a line comes back to the field by itself Insert and Discard do nothing, and after a Discard Live
  /// and Line, as a tap then is the second of a quick two meant for what stood there before. A starting value, not
  /// measured.
  static let settling = Duration.milliseconds(500)

  /// Whether the picture is paused.
  private(set) var paused = false
  /// Whether the person dictates, whose words wait until Send.
  var dictating = false
  /// Whether the person writes a line here, in Line, which waits until Insert.
  var line = false
  /// Whether where the waiting text goes on the Mac may have changed since it was typed, as the Mac's focus moved, the
  /// person clicked or control stopped: it never goes by itself, and the strip says so until it is sent or cleared.
  /// Anything typed then waits with it.
  var moved = false
  /// Whether the word composed in Live, where nothing else waits, was begun where the Mac's focus may have moved from:
  /// it is kept apart once chosen, and typing goes on live.
  var wordMoved = false
  /// The lines kept apart.
  private(set) var attempts: [Attempt] = []
  /// What was typed in Live over the paused picture, which goes as it is back.
  private(set) var ahead = TypedAhead()
  // The send in the field that may not have reached the Mac, as it was brought back; nil while it holds none.
  private var editing: Attempt?
  // When a line last came back to the field by itself.
  private var cameBack: Duration?
  // When Discard last emptied the field.
  private var discarded: Duration?
  // What went, from the strip and as typed in Live, with when, as long as a pause could still find it on its way.
  private var sent: [(attempt: Attempt, at: Duration)] = []
  private var typed: [(sent: TypingBuffer.Sent, at: Duration)] = []
  // How many of the last lines kept apart were typed in Live, the Mac's field not heard of since.
  private var justKept = 0
  // When something last went that may move the Mac's focus.
  private var lastMove: Duration?
  /// Whether what is typed over the pause, or was just before it, may go elsewhere now.
  private(set) var aheadMoved = false

  /// Whether committed text waits in the strip instead of going.
  var holds: Bool {
    dictating || moved || line
  }

  /// Whether nothing typed goes now, as the picture is paused or the person dictates: what is typed into a password
  /// field, which never waits, goes nowhere then. Once only the place moved, it goes as typed.
  var stops: Bool {
    paused || dictating
  }

  /// The strip sent `text`, at `time`, with Return after it or not.
  mutating func sent(_ text: String, returned: Bool, at time: Duration) {
    sent = sent.filter { time - $0.at <= Self.late } + [(Attempt(text: text, returned: returned), time)]
  }

  /// Typed in Live at `time`: over a paused picture it waits for it to be back, and otherwise it went.
  mutating func typed(_ sent: [TypingBuffer.Sent], at time: Duration) {
    guard !paused else {
      ahead.add(sent)
      return
    }
    typed = typed.filter { time - $0.at <= Self.late } + sent.map { ($0, time) }
  }

  /// Something went at `time` that may move the Mac's focus (``InputMessage/mayMoveFocus(holding:)``), or was begun
  /// that may, as ⌘ held for the next key.
  mutating func mayMove(at time: Duration) {
    lastMove = time
  }

  /// What a pause holds may go elsewhere now, as the Mac's focus moved, the visit began again, or the person clicked
  /// where the picture is paused.
  mutating func aheadMoves() {
    aheadMoved = aheadMoved || paused
  }

  /// The Mac posts nothing that came late, as one from before (``VisitInput/typesLate``): what went just before the
  /// pause is lost there, and what was typed after it never goes without it.
  mutating func lateIsLost() {
    aheadMoved = aheadMoved || !sent.isEmpty || !typed.isEmpty
  }

  /// The visit was seen to pause at `time`: what went within ``late`` before is on its way or lost, and what is typed
  /// next waits.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - leaving: Whether it paused as the person left Echo, when all that went before is first seen to the Mac.
  mutating func pause(at time: Duration, leaving: Bool = false) {
    paused = true
    sent.removeAll { leaving || time - $0.at > Self.late }
    typed.removeAll { leaving || time - $0.at > Self.late }
    aheadMoved = !leaving && lastMove.map { time - $0 <= Self.late } ?? false
  }

  /// The picture is back at `time`: what was typed over it goes, after what went just before, which a link that only
  /// fell silent still brings; or, where any of it may go elsewhere now, all of it is kept apart, each send and each
  /// line typed as its own.
  ///
  /// - Returns: What goes to the Mac now, in order.
  mutating func resume(at time: Duration) -> [TypingBuffer.Sent] {
    let over = ahead.sent
    if aheadMoved {
      attempts += sent.map(\.attempt)
      keepApart(typed.map(\.sent) + over)
    }
    paused = false
    ahead = TypedAhead()
    sent = []
    typed = []
    guard !aheadMoved else {
      return []
    }
    typed(over, at: time)
    return over
  }

  /// The word composed where the Mac's focus may have moved from is chosen: it is kept apart, and typing goes on live.
  mutating func wordChosen(_ word: [TypingBuffer.Sent]) {
    keepApart(word)
    // Begun for the field before, it is no password of the next.
    justKept = 0
    cleared()
  }

  /// Text typed in Live can't go as it is, as with a line break inside: it is kept apart, and typing goes on live. It
  /// is no password, so it goes before the lines a password field heard of next takes from the end.
  mutating func refuse(_ text: String) {
    attempts.insert(Attempt(text: text, returned: false, reason: .refused), at: attempts.count - justKept)
  }

  /// The Mac's field was heard of. In a password field what was typed since the last one was heard of may be the
  /// password, so none of it is kept.
  mutating func fieldHeard(secret: Bool) {
    if secret {
      typed = []
      ahead = TypedAhead()
      attempts.removeLast(justKept)
    }
    justKept = 0
  }

  /// What was typed over the paused picture is let go, sent nowhere.
  mutating func discardAhead() {
    ahead = TypedAhead()
  }

  /// Nothing is left in the field, sent, cleared or deleted: its note goes with its text. The uncertain sends stay,
  /// each for its own choice.
  mutating func cleared() {
    moved = false
    wordMoved = false
    editing = nil
  }

  /// Discard emptied the field at `time`, as ``cleared()``.
  mutating func discarded(at time: Duration) {
    discarded = time
    cleared()
  }

  /// Whether a tap on Live or Line at `time` may be the second of a quick two on Discard, in whose place the choice
  /// comes back, so it must not change it.
  func isDoubledChoice(at time: Duration) -> Bool {
    discarded.map { time - $0 < Self.settling } ?? false
  }

  /// What the field holds makes way for a line that is brought back: one written here waits its turn, and one that may
  /// not have reached the Mac is again among those, as it was edited, with its Return.
  mutating func putAside(_ text: String) {
    let reason = editing == nil ? Attempt.Reason.waits : .uncertain
    attempts.append(Attempt(text: text, returned: editing?.returned ?? false, reason: reason))
    justKept = 0
  }

  /// A line kept apart is brought back to the field: where it goes on the Mac is checked again, and what was said of a
  /// word composed there before goes with that word.
  ///
  /// - Parameter index: Its place.
  /// - Returns: It; nil for none there.
  mutating func bring(_ index: Int) -> Attempt? {
    guard let attempt = dropAttempt(index) else {
      return nil
    }
    editing = attempt.reason == .uncertain ? attempt : nil
    moved = true
    wordMoved = false
    return attempt
  }

  /// The line in the field was sent or discarded: the one written here that was last put aside comes back at `time`.
  ///
  /// - Parameter time: Now.
  /// - Returns: It; nil where none waits.
  mutating func bringNext(at time: Duration) -> Attempt? {
    guard let index = attempts.lastIndex(where: { $0.reason == .waits }) else {
      return nil
    }
    cameBack = time
    return bring(index)
  }

  /// Whether a tap at `time` may be the second of a quick two, the first of which emptied the field, so it must not act
  /// on the line that came back under it.
  func isDoubled(at time: Duration) -> Bool {
    cameBack.map { time - $0 < Self.settling } ?? false
  }

  /// A line kept apart is let go, as the person discarded it or took its text to edit.
  ///
  /// - Parameter index: Which, oldest first.
  /// - Returns: It; nil for none there.
  @discardableResult
  mutating func dropAttempt(_ index: Int) -> Attempt? {
    guard attempts.indices.contains(index) else {
      return nil
    }
    justKept = 0
    return attempts.remove(at: index)
  }

  // What was typed in Live is kept apart, each line as its own, its Return asked for after it as the strip's is.
  private mutating func keepApart(_ sent: [TypingBuffer.Sent]) {
    var typed = TypedAhead()
    typed.add(sent)
    let lines = typed.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    let kept = lines.indices.filter { !lines[$0].isEmpty }
      .map { Attempt(text: String(lines[$0]), returned: $0 < lines.count - 1) }
    attempts += kept
    justKept = kept.count
  }
}
