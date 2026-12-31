import EchoFront
import EchoWire

/// When typed text waits in the strip rather than going: while the person writes a line in Line, and once where it goes
/// may have changed. What is typed or dictated in Live over a paused picture goes by itself as the picture is back,
/// unless where it goes may have changed meanwhile: the Mac's focus moved with no Tab, Return or Esc on its way that
/// took it, the visit began again on a new link, or a click or a shortcut went just before the pause, which may not
/// have arrived; or unless a key in it would go as another. Then it is kept apart with what went just before the pause,
/// to look at, edit again or discard; none of it ever goes again by itself, nor does the rest of it, typed as the
/// picture is back (``restWithin``), or a fix of it, and then typing goes as typed. Kept apart too are a word an input
/// method composes in Live as that happens, once it is chosen, and text typed in Live that can't go as it is, as with a
/// line break inside: in Live nothing typed waits in the field. The line being written as one comes back to edit waits
/// among them for its turn, and is back once that one is sent or discarded. What is typed in Live may be a password
/// until the Mac names the field it goes into as an ordinary text one, and again once anything may have left that
/// field: it shows as dots then, which never turn into letters again. A password never waits, and once some of it went
/// nowhere only Deletes go until the person clears its field (``keepsPassword(_:at:)``). A pause never empties the
/// strip; only Clear, a discard and the end of the visit do, and nothing of it is kept on disk. Pure.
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
      /// Said, and never sent, as the talk was cut short before the person chose what to do with it.
      case unsent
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

    /// Whether what may not have reached the Mac is keys alone, as a Return, with nothing to read, and so to edit.
    var isKeys: Bool {
      reason == .uncertain && text.allSatisfy { $0.isWhitespace || $0 == TypedAhead.deletes }
    }
  }

  // Something typed in Live.
  private struct Typed {
    let sent: TypingBuffer.Sent
    // When it was typed, or went as the picture was back.
    var at: Duration
    // Whether it waits for the picture to be back, or is kept apart since, rather than having gone.
    var waits: Bool
    // Whether it may be a password's.
    var hidden: Bool
    // Whether the Mac's field was heard of since, so it is no password for one heard of next.
    var heard = false
    // Whether a Tab, a click or a shortcut came after it, so it is no part of a password typed since.
    var past = false
  }

  /// How long before a pause is seen what went may still have been lost there: a pause is seen a second to a second and
  /// a quarter after the last reply, and a slow link takes a quarter of a second more. Worked out so, not measured.
  static let late = Duration.milliseconds(1500)

  /// How soon after a pause that kept typing from the Mac, or after the last typed since, the rest of it comes; what is
  /// typed later is something new. A starting value, not measured.
  static let restWithin = Duration.seconds(1)

  /// How long after a pause kept dots apart, or after the last typed since, the password field they were typed for may
  /// still be named: Chrome names its fields two to three seconds into a new session. A starting value, not measured.
  static let namedWithin = Duration.seconds(5)

  // The keys that may leave the Mac's field for another by themselves.
  private static let leavesField: Set<UInt16> = [KeyCode.tab, KeyCode.returnKey, KeyCode.enter, KeyCode.escape]

  /// How long after the last of a password went nowhere a Delete still mends a slip in it; one later clears the field
  /// there, as the line that asks for that has been read by then. A starting value, not measured.
  static let slip = Duration.seconds(2)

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
  /// Whether what waits was said, and a word of it is being fixed, so it is sent as what is said is.
  var said = false
  // The lines kept apart, but for those typed in Live last, which more may still join.
  private var apart: [Attempt] = []
  // The send in the field that may not have reached the Mac, as it was brought back; nil while it holds none.
  private var editing: Attempt?
  // When a line last came back to the field by itself.
  private var cameBack: Duration?
  // When Discard last emptied the field.
  private var discarded: Duration?
  // What went, from the strip and as typed in Live, with when, as long as a pause could still find it on its way; and
  // with what was typed so, what is typed in Live over the paused picture, or was and is kept apart since, as long as
  // more may join it.
  private var sent: [(attempt: Attempt, at: Duration)] = []
  private var typed: [Typed] = []
  // When the picture came back and what was typed over it couldn't go, or more of that was typed since; nil once
  // nothing joins it (``closes()``).
  private var restAt: Duration?
  // When something last went that may move the Mac's focus, or that moved with nothing sent that took it; and whether
  // a click, a shortcut or a paste did it that the Mac has said nothing of since, so it may be lost.
  private var lastMove: (at: Duration, unanswered: Bool)?
  // When text or a key other than a modifier last went, and whether into a password field, as long as a pause could
  // still find it on its way.
  private var went: (at: Duration, secret: Bool)?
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
  // Whether what went just before the pause may be lost.
  private var lost = false
  // When the last of a password went nowhere, once a pause kept some of it from the Mac's field or may have lost what
  // went of it just before; nil while that field has all of it.
  private var cut: Duration?

  /// Whether the Mac's password field may hold only part of what was typed: until the person clears it there, clicks,
  /// goes to another with ⇧Tab, or the focus there goes to an ordinary field or to none.
  var passwordCut: Bool {
    cut != nil
  }

  /// What was typed in Live over the paused picture, which goes as it is back or is kept apart then; nil for nothing,
  /// and for more of what an earlier pause kept apart, which stands with it among the ``attempts``.
  var ahead: Attempt? {
    joins ? nil : Self.line(typed.filter(\.waits))
  }

  /// The lines kept apart.
  var attempts: [Attempt] {
    joins ? apart + Self.lines(Self.line(typed.filter(\.waits))) : apart
  }

  /// Whether more may still join what a pause kept apart. All the keyboard has to fix is of that then, none of it on
  /// the Mac.
  var joins: Bool {
    restAt != nil
  }

  /// Whether committed text waits in the strip instead of going.
  var holds: Bool {
    moved || line
  }

  /// Whether what is typed at `time` is the rest of what a pause kept from the Mac, which is kept from it too: half a
  /// line never goes without its start, the Return after it least of all. After keys alone, though, another is no rest
  /// of them but one pressed again, which goes.
  ///
  /// - Parameters:
  ///   - sent: What is typed; text unless said.
  ///   - time: When.
  /// - Returns: Whether it is.
  func keepsRest(_ sent: [TypingBuffer.Sent] = [], at time: Duration) -> Bool {
    guard let restAt, time - restAt < Self.restWithin else {
      return false
    }
    return typed.isEmpty || sent.isEmpty || !typed.allSatisfy(\.sent.isKey) || !sent.allSatisfy(\.isKey)
  }

  // Whether what is typed at `time` is kept from the Mac.
  private func keeps(at time: Duration) -> Bool {
    paused || keepsRest(at: time)
  }

  /// Something is typed or composed at `time`. As the rest of what a pause kept from the Mac, or over the next pause,
  /// more of it may follow; else nothing joins that any more, and typing goes as typed.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - isRest: Whether it is that rest however late it comes, as a fix of it or the end of a phrase dictated in it.
  mutating func typesOn(at time: Duration, isRest: Bool) {
    guard joins else {
      return
    }
    if isRest || keeps(at: time) {
      restAt = time
    } else {
      closes()
    }
  }

  /// The strip sent `text`, at `time`, with Return after it or not.
  mutating func sent(_ text: String, returned: Bool, at time: Duration) {
    passes(to: time)
    sent.append((Attempt(text: text, returned: returned), time))
  }

  /// Typed in Live at `time`: over a paused picture it waits for it to be back, as the rest of what a pause kept apart
  /// it joins that, and otherwise it went.
  mutating func typed(_ sent: [TypingBuffer.Sent], at time: Duration) {
    passes(to: time)
    let waits = paused || keepsRest(sent, at: time)
    for item in sent {
      // What goes on after dots is dots too.
      let hidden = !named || left != nil || waits && typed.contains(where: \.hidden)
      typed.append(Typed(sent: item, at: time, waits: waits, hidden: hidden))
      // A Return or Tab that waits is to leave the field before what is typed after it goes.
      if waits, case .typed(let character) = item, let key = CommittedText.key(character) {
        mayLeave(at: time, submits: key == KeyCode.returnKey)
      }
    }
  }

  /// Something was typed into the Mac's password field. Over a pause it goes nowhere, and once some of the password
  /// did, no more of it goes, a Return least of all, however long it takes; only a Delete does, so the person sees the
  /// field clear there.
  ///
  /// - Parameters:
  ///   - sent: What was typed.
  ///   - time: When.
  /// - Returns: Whether it goes nowhere.
  mutating func keepsPassword(_ sent: [TypingBuffer.Sent], at time: Duration) -> Bool {
    guard paused || cut != nil && sent != [.delete] else {
      return false
    }
    drops(sent, at: time)
    return true
  }

  /// Text went to the Mac at `time`, with no ⌘ or ⌃ held.
  ///
  /// - Parameters:
  ///   - secret: Whether into a password field.
  ///   - time: When.
  mutating func went(secret: Bool, at time: Duration) {
    went = (time, secret)
    closes()
  }

  /// A key went down on the Mac at `time`, with no ⌘ or ⌃ held. A Delete there clears a password cut short, unless it
  /// comes so soon that it mends a slip (``slip``); one with ⌥ takes all of it, however soon, as no password field
  /// tells its words apart; and ⇧Tab leaves its field.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - modifiers: What is held with it; nothing unless said.
  ///   - secret: Whether in a password field; not unless said.
  ///   - time: When.
  mutating func pressed(_ code: UInt16, with modifiers: Modifiers = [], secret: Bool = false, at time: Duration) {
    if !KeyCode.isModifier(code) {
      went(secret: secret, at: time)
    }
    let clears = modifiers.contains(.option) || cut.map { time - $0 >= Self.slip } ?? false
    if code == KeyCode.tab || code == KeyCode.delete && clears {
      cut = nil
    }
    if Self.leavesField.contains(code) {
      unanswered.append(time)
      mayLeave(at: time, submits: code != KeyCode.tab)
    }
  }

  /// Something went at `time` that may move the Mac's focus (``InputMessage/mayMoveFocus(holding:)``), or was begun
  /// that may.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - begun: Whether it was only begun, as ⌘ held for the next key or the Mac's focus asked for anew, and changed
  ///     nothing there yet; it wasn't unless said.
  mutating func mayMove(at time: Duration, begun: Bool = false) {
    // What was only begun answers no click just before it.
    lastMove = (time, !begun || movedJust(before: time) && lastMove?.unanswered == true)
    if !begun {
      closes()
      // From here the password is the person's to judge: a ⌘A or a click there is how a field is cleared too, and only
      // they see what a ⌘V left in it.
      if !paused {
        cut = nil
      }
    }
    // What was only begun left no field yet, so what was typed before may still be part of its password.
    mayLeave(at: time, submits: begun)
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

  /// What a pause holds never goes by itself now, as where it goes may have changed, or it would go as other keys than
  /// the person pressed.
  ///
  /// - Parameter loses: Whether what went just before the pause may be lost too, as the visit began again; it may
  ///   unless said.
  mutating func aheadMoves(loses: Bool = true) {
    aheadMoved = aheadMoved || paused
    lost = lost || loses && paused
    if loses {
      // No field the Mac names from here on is where a lost Tab or click went.
      left?.alone = false
    }
  }

  /// The Mac posts nothing that came late, as one from before (``VisitInput/typesLate``): what went just before the
  /// pause is lost there, and what was typed after it never goes without it.
  mutating func lateIsLost() {
    if went != nil {
      aheadMoves()
    }
  }

  /// The visit was seen to pause at `time`: what went within ``late`` before is on its way or lost, and what is typed
  /// next waits. What could still join what the last pause kept apart as this one began, up to ``late`` before, does.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - leaving: Whether it paused as the person left Echo, when all that went before is first seen to the Mac.
  mutating func pause(at time: Duration, leaving: Bool = false) {
    if leaving || !keepsRest(at: time - Self.late) {
      closes()
    }
    passes(to: time)
    paused = true
    if leaving {
      sent = []
      typed = []
      went = nil
    }
    if leaving || !movedJust(before: time) {
      lastMove = nil
    }
    aheadMoved = joins || lastMove != nil
    lost = false
  }

  /// Whether the Mac's focus moved by itself, or something went that may move it, so shortly before `time` that what
  /// went meanwhile may be lost there (``late``).
  func movedJust(before time: Duration) -> Bool {
    lastMove.map { time - $0.at <= Self.late } ?? false
  }

  /// The picture is back at `time`: what was typed over it goes, after what went just before, which a link that only
  /// fell silent still brings; or, where any of it may go elsewhere now, all of it is kept apart, each send and each
  /// line typed as its own, and so is the rest of it, typed from there on. What went of a password is only said to be
  /// cut short.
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
      // Once a click is lost, the Mac drops what was typed after it too.
      if lost || lastMove?.unanswered == true, went?.secret == true {
        cut = cut ?? time
      }
      let starts = joins || wordMoved || !sent.isEmpty || Self.line(typed) != nil
      restAt = time
      apart += sent.map(\.attempt)
      for index in typed.indices {
        typed[index].waits = true
      }
      if !starts {
        closes()
      }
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
    closes()
    apart += Self.lines(Attempt(text: TypedAhead(word).text, returned: false))
    cleared()
  }

  /// Text typed in Live can't go as it is, as with a line break inside: it is kept apart, and typing goes on live. It
  /// is no password, so no password field heard of next takes it.
  mutating func refuse(_ text: String) {
    apart.append(Attempt(text: text, returned: false, reason: .refused))
  }

  /// What the person said is kept apart, never sent, as their talk was cut short.
  mutating func keepUnsent(_ text: String) {
    apart.append(Attempt(text: text, returned: false, reason: .unsent))
  }

  /// The Mac's field was heard of at `time`. Focus newly placed over a pause, or just before one is seen, is where a
  /// Tab, Return or Esc sent before that took it, one for each, and else may be anywhere. An ordinary text field newly
  /// placed is where the one thing that may have left the last one went, so what was typed after it is no password; the
  /// same one again may have been told before that arrived, and says nothing of it. What was typed over a pause, or is
  /// kept apart since, may show as dots by then, and stays so. In a password field what was typed since the last one
  /// was heard of may be the password, and so may any line that shows dots, so none of it is kept.
  ///
  /// - Parameters:
  ///   - field: What the focus is in.
  ///   - turned: Whether focus was newly placed since the Mac last said.
  ///   - time: When.
  mutating func fieldHeard(_ field: Focus.Field, turned: Bool, at time: Duration) {
    passes(to: time)
    if turned, unanswered.isEmpty {
      lastMove = (time, false)
      aheadMoved = aheadMoved || paused
      // Not where a click took it, as what was typed after that click went there too.
      lost = lost || paused && left == nil
    } else if turned {
      unanswered.removeFirst()
    }
    // A password field newly placed may only answer a click or a Tab from before the pause: it isn't cleared by that.
    if !paused, field == .text || field == .notText {
      cut = nil
    }
    let answers = turned && (left?.alone ?? !named)
    if answers {
      left = nil
    }
    named = field == .text
    if field == .secret {
      takesPassword(at: time)
    } else if named, left == nil {
      for index in typed.indices {
        typed[index].heard = true
        typed[index].hidden = typed[index].hidden && (!answers || paused || joins)
      }
    }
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
    said = false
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
    closes()
    apart.append(Attempt(text: text, returned: editing?.returned ?? false, reason: reason, shown: shown))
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
    said = false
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

  /// A line kept apart is let go, as the person discarded it or took its text to edit, and what is typed next is no
  /// rest of it.
  ///
  /// - Parameter index: Which, oldest first.
  /// - Returns: It; nil for none there.
  @discardableResult
  mutating func dropAttempt(_ index: Int) -> Attempt? {
    guard attempts.indices.contains(index) else {
      return nil
    }
    if !apart.indices.contains(index) {
      closes()
    }
    return apart.remove(at: index)
  }

  // Something went at `time`, or is to over the pause, that may leave the Mac's field: what is typed next may be a
  // password, until the Mac names the field it went to, and what was typed before is no part of that one, unless the
  // key `submits` what is in a field.
  private mutating func mayLeave(at time: Duration, submits: Bool = false) {
    passes(to: time)
    let keeps = keeps(at: time)
    left = (time, !keeps && left == nil && !typed.contains(where: \.hidden))
    for index in typed.indices where !submits {
      typed[index].past = true
    }
  }

  // The Mac's field is a password field: what was typed since a field was last heard of may be the password, and is
  // kept no more. What of it was typed just now and never went cuts the password short, dots also where their field is
  // named late.
  private mutating func takesPassword(at time: Duration) {
    let taken = typed.filter { $0.hidden || !$0.heard }
    typed.removeAll { $0.hidden || !$0.heard }
    apart.removeAll(where: \.hides)
    let password = taken.filter { !$0.past }
    if password.contains(where: { !$0.waits }) {
      went?.secret = true
    }
    let isLate = restAt.map { time - $0 < Self.namedWithin } ?? false
    if keeps(at: time) && taken.contains(where: \.waits) || isLate && taken.contains(where: \.hidden) {
      let dropped = password.filter(\.waits)
      drops(dropped.map(\.sent), at: time)
    }
  }

  // Some of a password goes nowhere, so nothing typed after it over a pause goes by itself. A Return is none of it, and
  // a Tab as good as some: what was to follow it into the next field would go into this one.
  private mutating func drops(_ password: [TypingBuffer.Sent], at time: Duration) {
    let cuts = password.contains { sent in
      guard case .typed(let character) = sent else {
        return true
      }
      return CommittedText.key(character) != KeyCode.returnKey
    }
    if cuts {
      cut = time
    }
    aheadMoved = aheadMoved || paused
  }

  /// The lines typed in Live last and kept apart are whole: nothing joins them any more.
  mutating func closes() {
    guard joins else {
      return
    }
    apart = attempts
    typed.removeAll(where: \.waits)
    restAt = nil
  }

  // While typing goes to the Mac, what went longer than ``late`` ago arrived, and what may have left the Mac's field
  // that long ago left it for none, or the Mac would have said so.
  private mutating func passes(to time: Duration) {
    guard !keeps(at: time) else {
      return
    }
    sent.removeAll { time - $0.at > Self.late }
    typed.removeAll { !$0.waits && time - $0.at > Self.late }
    went = went.flatMap { time - $0.at > Self.late ? nil : $0 }
    unanswered.removeAll { time - $0 > Self.late }
    guard let left, time - left.at > Self.late else {
      return
    }
    self.left = nil
    // What never went may have been meant for a field the focus never reached, so it stays as it shows.
    for index in typed.indices where named && !typed[index].waits {
      typed[index].hidden = false
    }
  }

  // What was typed in Live as one line, what may be a password shown as dots; nil for nothing.
  private static func line(_ typed: [Typed]) -> Attempt? {
    var (text, shown) = (TypedAhead(), TypedAhead())
    for item in typed {
      text.add([item.sent])
      shown.add([item.sent], hidden: item.hidden)
    }
    return text.text.isEmpty ? nil : Attempt(text: text.text, returned: false, shown: shown.text)
  }

  // What was typed in Live as lines to keep apart, each as its own, its Return asked for after it as the strip's is,
  // and a blank one among them left out; keys alone, as the Space that plays a film, as one.
  private static func lines(_ whole: Attempt?) -> [Attempt] {
    guard let whole, !whole.text.isEmpty else {
      return []
    }
    guard !whole.isKeys else {
      return [whole]
    }
    let texts = whole.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    let shown = whole.shown.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    var lines = zip(texts, shown)
      .map { Attempt(text: String($0), returned: true, shown: String($1)) }
    lines[lines.count - 1].returned = false
    return lines.filter { !$0.isKeys }
  }
}
