import EchoFront
import EchoWire

/// When typed text waits in the strip rather than going: while the person writes a line in Line, and once where it goes
/// may have changed. What is typed or dictated in Live over a paused picture goes by itself as the picture is back,
/// unless where it goes may have changed meanwhile: the Mac's focus moved with no Tab, Return or Esc on its way that
/// took it, the visit began again on a new link, or a click or a shortcut went just before the pause, which may not
/// have arrived. Then it is kept apart with what went just before the pause, to look at, edit again or discard; none of
/// it ever goes again by itself, and what is typed next goes as typed. So is a word an input method composes in Live as
/// that happens, once it is chosen, and text typed in Live that can't go as it is, as with a line break inside: in Live
/// nothing typed waits in the field. The line being written as one comes back to edit waits among them for its turn,
/// and is back once that one is sent or discarded. What is typed in Live may be a password until the Mac names the
/// field it goes into as an ordinary text one, and again once anything may have left that field: it shows as dots then.
/// A pause never empties the strip; only Clear, a discard and the end of the visit do, and nothing of it is kept on
/// disk. Pure.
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
    var reason: Reason
    /// Its text as the strip shows it, each character that may be a password's as a dot.
    var shown: String

    init(text: String, returned: Bool, reason: Reason = .uncertain, shown: String? = nil) {
      self.text = text
      self.returned = returned
      self.reason = reason
      self.shown = shown ?? text
    }

    /// Whether some of it may be a password.
    var hides: Bool {
      shown != text
    }
  }

  // Something typed in Live.
  private struct Typed {
    let sent: TypingBuffer.Sent
    // When it was typed, or went as the picture was back.
    var at: Duration
    // Whether it waits for the picture to be back, rather than having gone.
    var waits: Bool
    // Whether it may be a password's.
    var hidden: Bool
    // Whether the Mac's field was heard of since, so it is no password for one heard of next.
    var heard = false
  }

  /// How long before a pause is seen what went may still have been lost there: a pause is seen a second to a second and
  /// a quarter after the last reply, and a slow link takes a quarter of a second more. Worked out so, not measured.
  static let late = Duration.milliseconds(1500)

  // The keys that may leave the Mac's field for another by themselves.
  private static let leavesField: Set<UInt16> = [KeyCode.tab, KeyCode.returnKey, KeyCode.enter, KeyCode.escape]

  /// How long after a line comes back to the field by itself Insert and Discard do nothing, and after a Discard Live
  /// and Line, as a tap then is the second of a quick two meant for what stood there before. A starting value, not
  /// measured.
  static let settling = Duration.milliseconds(500)

  /// Whether the picture is paused.
  private(set) var paused = false
  /// Whether the person dictates, or the last words of what they said may still come.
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
  // The send in the field that may not have reached the Mac, as it was brought back; nil while it holds none.
  private var editing: Attempt?
  // When a line last came back to the field by itself.
  private var cameBack: Duration?
  // When Discard last emptied the field.
  private var discarded: Duration?
  // What went, from the strip and as typed in Live, with when, as long as a pause could still find it on its way; and
  // after what was typed so, what is typed in Live over the paused picture.
  private var sent: [(attempt: Attempt, at: Duration)] = []
  private var typed: [Typed] = []
  // How many of the last lines kept apart were typed in Live since the Mac's field was last heard of and since anything
  // may have left it.
  private var justKept = 0
  // When something last went that may move the Mac's focus.
  private var lastMove: Duration?
  // When a key other than a modifier last went, as long as a pause could still find it on its way.
  private var lastKey: Duration?
  // When each Tab, Return and Esc went that no focus newly placed has answered, as long as a pause could still find it
  // on its way.
  private var unanswered: [Duration] = []
  // Whether the field the Mac last named is an ordinary text one.
  private var named = false
  // When something last went, or was done over the pause, that may have left that field, and whether it alone did, so
  // that focus newly placed next is where it went; nil once the Mac said where, or had the time to.
  private var left: (at: Duration, alone: Bool)?
  /// Whether what is typed over the pause, or was just before it, may go elsewhere now.
  private(set) var aheadMoved = false
  /// Whether some of a password typed over a pause went nowhere, so the Mac's field holds only part of it: until Return
  /// or Tab goes, the person clicks or the focus there moves.
  private(set) var passwordCut = false

  /// What was typed in Live over the paused picture, which goes as it is back; nil for nothing to read.
  var ahead: Attempt? {
    Self.line(typed.filter(\.waits))
  }

  /// Whether committed text waits in the strip instead of going.
  var holds: Bool {
    moved || line
  }

  /// Whether nothing typed goes now, as the picture is paused or the person dictates: what is typed into a password
  /// field, which never waits, goes nowhere then. Once only the place moved, it goes as typed.
  var stops: Bool {
    paused || dictating
  }

  /// The strip sent `text`, at `time`, with Return after it or not.
  mutating func sent(_ text: String, returned: Bool, at time: Duration) {
    passes(to: time)
    sent.append((Attempt(text: text, returned: returned), time))
  }

  /// Typed in Live at `time`: over a paused picture it waits for it to be back, and otherwise it went.
  mutating func typed(_ sent: [TypingBuffer.Sent], at time: Duration) {
    passes(to: time)
    for item in sent {
      typed.append(Typed(sent: item, at: time, waits: paused, hidden: !named || left != nil))
      // A Return or Tab that waits is to leave the field before what is typed after it goes.
      if paused, case .typed(let character) = item, CommittedText.key(character) != nil {
        mayLeave(at: time)
      }
    }
  }

  /// A key went down on the Mac at `time`, with no ⌘ or ⌃ held.
  mutating func pressed(_ code: UInt16, at time: Duration) {
    if !KeyCode.isModifier(code) {
      lastKey = time
    }
    if Self.leavesField.contains(code) {
      unanswered.append(time)
      mayLeave(at: time)
    }
  }

  /// Something went at `time` that may move the Mac's focus (``InputMessage/mayMoveFocus(holding:)``), or was begun
  /// that may, as ⌘ held for the next key.
  mutating func mayMove(at time: Duration) {
    lastMove = time
    mayLeave(at: time)
  }

  /// The person acted on the Mac at `time` where the picture is paused, as by a touch on it or on the dimmed keys, or
  /// by a hardware key that writes nothing, which goes nowhere: what is typed next may be meant for where it would have
  /// gone.
  mutating func acts(at time: Duration) {
    guard paused else {
      return
    }
    aheadMoved = true
    mayLeave(at: time)
  }

  /// What a pause holds may go elsewhere now, as the visit began again or control didn't come back.
  mutating func aheadMoves() {
    aheadMoved = aheadMoved || paused
  }

  /// Something typed for a password field over the pause went nowhere: nothing typed after it goes without it, a Return
  /// least of all.
  mutating func cutsPassword() {
    passwordCut = true
    aheadMoves()
  }

  /// The Mac posts nothing that came late, as one from before (``VisitInput/typesLate``): what went just before the
  /// pause is lost there, and what was typed after it never goes without it.
  mutating func lateIsLost() {
    aheadMoved = aheadMoved || lastKey != nil || !sent.isEmpty || typed.contains { !$0.waits }
  }

  /// The visit was seen to pause at `time`: what went within ``late`` before is on its way or lost, and what is typed
  /// next waits.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - leaving: Whether it paused as the person left Echo, when all that went before is first seen to the Mac.
  mutating func pause(at time: Duration, leaving: Bool = false) {
    passes(to: time)
    paused = true
    if leaving {
      sent = []
      typed = []
      lastKey = nil
    }
    aheadMoved = !leaving && lastMove.map { time - $0 <= Self.late } ?? false
  }

  /// The picture is back at `time`: what was typed over it goes, after what went just before, which a link that only
  /// fell silent still brings; or, where any of it may go elsewhere now, all of it is kept apart, each send and each
  /// line typed as its own.
  ///
  /// - Returns: What goes to the Mac now, in order.
  mutating func resume(at time: Duration) -> [TypingBuffer.Sent] {
    paused = false
    // What may have left the field just before the pause may reach the Mac only now.
    left?.at = time
    defer {
      sent = []
    }
    guard !aheadMoved else {
      attempts += sent.map(\.attempt) + Self.lines(Self.line(typed))
      justKept = Self.lines(Self.line(typed.filter { !$0.heard })).count
      typed = []
      return []
    }
    typed.removeAll { !$0.waits }
    for index in typed.indices {
      typed[index].at = time
      typed[index].waits = false
    }
    return TypedAhead(typed.map(\.sent)).sent
  }

  /// The word composed where the Mac's focus may have moved from is chosen: it is kept apart, and typing goes on live.
  mutating func wordChosen(_ word: [TypingBuffer.Sent]) {
    attempts += Self.lines(Attempt(text: TypedAhead(word).text, returned: false))
    // Begun for the field before, it is no password of the next.
    justKept = 0
    cleared()
  }

  /// Text typed in Live can't go as it is, as with a line break inside: it is kept apart, and typing goes on live. It
  /// is no password, so it goes before the lines a password field heard of next takes from the end.
  mutating func refuse(_ text: String) {
    attempts.insert(Attempt(text: text, returned: false, reason: .refused), at: attempts.count - justKept)
  }

  /// The Mac's field was heard of at `time`. Focus newly placed over a pause is where a Tab, Return or Esc sent just
  /// before took it, one for each, and otherwise may be anywhere. An ordinary text field newly placed is where the one
  /// thing that may have left the last one went, so what was typed after it shows; the same one again may have been
  /// told before that arrived, and says nothing of it. In a password field what was typed since the last one was heard
  /// of may be the password, and so may any line that shows dots, so none of it is kept.
  ///
  /// - Parameters:
  ///   - field: What the focus is in.
  ///   - turned: Whether focus was newly placed since the Mac last said.
  ///   - time: When.
  mutating func fieldHeard(_ field: Focus.Field, turned: Bool, at time: Duration) {
    passes(to: time)
    if turned, unanswered.isEmpty {
      aheadMoves()
    } else if turned {
      unanswered.removeFirst()
    }
    passwordCut = passwordCut && (paused || !turned)
    let answers = turned && left?.alone != false
    if answers {
      left = nil
    }
    named = field == .text
    if field == .secret {
      let waited = typed.count(where: \.waits)
      typed.removeAll { $0.hidden || !$0.heard }
      if justKept > 0 || typed.count(where: \.waits) < waited {
        cutsPassword()
      }
      attempts.removeLast(justKept)
      attempts.removeAll(where: \.hides)
    } else if named, left == nil {
      if answers {
        uncovers()
      }
      for index in typed.indices {
        typed[index].heard = true
      }
    } else {
      return
    }
    justKept = 0
  }

  /// What was typed over the paused picture is let go, sent nowhere.
  mutating func discardAhead() {
    typed.removeAll(where: \.waits)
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
    let shown = editing?.hides == true ? TypedAhead.dots(text) : text
    attempts.append(Attempt(text: text, returned: editing?.returned ?? false, reason: reason, shown: shown))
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

  // Something went at `time`, or is to over the pause, that may leave the Mac's field: what is typed next may be a
  // password, until the Mac names the field it went to.
  private mutating func mayLeave(at time: Duration) {
    passes(to: time)
    left = (time, !paused && left == nil && !typed.contains(where: \.hidden))
    passwordCut = passwordCut && paused
    justKept = 0
  }

  // While the picture isn't paused, what went longer than ``late`` ago arrived, and what may have left the Mac's field
  // that long ago left it for none, or the Mac would have said so.
  private mutating func passes(to time: Duration) {
    guard !paused else {
      return
    }
    sent.removeAll { time - $0.at > Self.late }
    typed.removeAll { time - $0.at > Self.late }
    lastKey = lastKey.flatMap { time - $0 > Self.late ? nil : $0 }
    unanswered.removeAll { time - $0 > Self.late }
    guard let left, time - left.at > Self.late else {
      return
    }
    self.left = nil
    justKept = 0
    if named {
      uncovers()
    }
  }

  // What was typed since anything may have left the Mac's field went into an ordinary text one, so it shows.
  private mutating func uncovers() {
    for index in typed.indices {
      typed[index].hidden = false
    }
    for index in attempts.indices.suffix(justKept) {
      attempts[index].shown = attempts[index].text
    }
  }

  // What was typed in Live as one line to read, what may be a password shown as dots; nil for nothing to read.
  private static func line(_ typed: [Typed]) -> Attempt? {
    var (text, shown) = (TypedAhead(), TypedAhead())
    for item in typed {
      text.add([item.sent])
      shown.add([item.sent], hidden: item.hidden)
    }
    return text.text.isEmpty ? nil : Attempt(text: text.text, returned: false, shown: shown.text)
  }

  // What was typed in Live as lines to keep apart, each as its own, its Return asked for after it as the strip's is.
  private static func lines(_ whole: Attempt?) -> [Attempt] {
    guard let whole else {
      return []
    }
    let texts = whole.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    let shown = whole.shown.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    var lines = zip(texts, shown)
      .map { Attempt(text: String($0), returned: true, shown: String($1)) }
    lines[lines.count - 1].returned = false
    return lines.filter { !$0.text.isEmpty }
  }
}
