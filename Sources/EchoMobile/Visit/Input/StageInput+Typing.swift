import EchoFront
import EchoUI
import EchoWire

extension StageInput {
  /// The keys row's Keyboard key: the on-screen keyboard comes while controlling, or while paused with control to come
  /// back, or goes; one that would have come back by itself stays away.
  func toggleKeyboard() {
    fieldKeyboard.personChose()
    typing = !keyboardAsked && (controlling || controlReturns)
  }

  /// The on-screen keyboard went by its own key, for the card of the Mac's windows, or as its text input stopped taking
  /// the keys: the person's own hide only while it was still up.
  func keyboardHidden() {
    guard typing else {
      return
    }
    fieldKeyboard.personChose()
    typing = false
  }

  /// Committed text from the keyboard, at its selection or in place of what an input method composed; dropped while
  /// the dictation control stopped during still gives words.
  ///
  /// - Parameter text: The text.
  func type(_ text: String) {
    // With the keyboard the person's again, one character is typed by hand, unless iOS took words back for it.
    if dictationEnds != nil, text.count == 1, words.buffer.dictated?.tookBack != true {
      dictationEnded()
    }
    guard !words.dropsWords else {
      return
    }
    // Q while Switch Apps is held quits the app picked in the Mac's switcher, and is never text here.
    if text.lowercased() == "q", keys.quitPicked() {
      return
    }
    // The keyboard's Return inserts what waits, and only where it was written for: in Line with no Return on the Mac,
    // and in Live, as over a line back to edit, with one; over what was said it is ✓, as while the person talks. One
    // that comes while the person dictates may be spoken.
    if !secret, line || !words.hold.dictating && !words.buffer.waiting.isEmpty, text.count == 1,
      let character = text.first,
      CommittedText.key(character) == KeyCode.returnKey
    {
      if words.buffer.marked == nil, !words.hold.moved {
        sendTyped(returning: !line && !words.hold.said)
      }
      return
    }
    go { $0.insert(text, held: keys.rowModifiers) }
  }

  /// Text written into Line's line as it is, line breaks and all, as a paste writes it.
  ///
  /// - Parameter text: The text.
  func writeLine(_ text: String) {
    go { $0.insert(text) }
  }

  /// What the person said goes to the Mac at its caret, as text with nothing held, so no word of it is a shortcut; then
  /// Return, as the keyboard's, with what the keys row holds. Over a paused picture it waits as typed text does. An
  /// empty line left in Line ends, as nothing is written in it.
  ///
  /// - Parameters:
  ///   - words: What they said; nothing goes for nothing said.
  ///   - returning: Whether Return follows it.
  func say(_ words: String, returning: Bool) {
    guard !words.isEmpty else {
      return
    }
    dictationEnded()
    if typed.leavesLine {
      line = false
    }
    let text = TalkSpacing.spaced(words, after: self.words.buffer.tail)
    go { buffer in
      buffer.insert(text)
        .map(\.spoken)
    }
    if returning {
      go { $0.insert("\n", held: keys.rowModifiers) }
    }
    haptics.feel(.lineSent)
  }

  /// What the person said stays here, apart in the strip and unsent, as their talk was cut short. Not once the visit
  /// is over, as it would wait for the next Mac.
  ///
  /// - Parameter words: What they said; nothing for nothing said.
  func keepSaid(_ words: String) {
    guard !words.isEmpty, visit != nil else {
      return
    }
    self.words.hold.keepUnsent(words)
    showTyped()
  }

  /// The person fixes what they said before it goes: their talk is over, and it waits here with a word of it selected
  /// and the keyboard up, in Line where they keep that for the Mac, else in Live. It goes where ``say(_:returning:)``
  /// would have it, a space before it where that would put one.
  ///
  /// - Parameters:
  ///   - said: What they said, on one line.
  ///   - word: The word they tapped, in units of it; nil for the caret at its end.
  func fix(_ said: String, at word: Range<Int>?) {
    dictationEnded()
    let text = TalkSpacing.spaced(said, after: words.buffer.tail)
    let before = text.utf16.count - said.utf16.count
    endTalk = nil
    // Before the words are here, as only an empty field takes up the Line the person keeps.
    let was = keyboardAsked
    typing = true
    keyboardLent = !was
    words.fix(text, selecting: word.map { ($0.lowerBound + before)..<($0.upperBound + before) })
    tellTyped()
  }

  /// The person tapped the words waiting in the strip: the word there is selected, to be written over, and the keyboard
  /// comes if it was away. Nothing while an input method composes, whose word a selection would cut short.
  ///
  /// - Parameter letter: The letter they tapped, counted from the words' start; nil past them, for the caret at their
  ///   end.
  func pickTyped(at letter: Int?) {
    guard controlling || controlReturns, !words.buffer.unsent.isEmpty, words.buffer.marked == nil else {
      return
    }
    typing = true
    words.select(letter.flatMap { WordAt.word(at: $0, in: words.buffer.unsent) })
    tellTyped()
  }

  /// Where the keyboard's text starts, in units of the text here. While its Delete goes to the Mac, one unit before,
  /// standing for the Mac's own text before its caret, which was never typed here: the keyboard repeats a held Delete
  /// only while its caret isn't at the text's start, and stops it after the first Delete otherwise, so a held Delete
  /// would stop as soon as nothing typed here is left. At the start otherwise, and just after a Delete took the last
  /// of the text waiting here, so that held Delete stops there.
  var keyboardStart: Int {
    controlling && deletesOnMac && !words.emptiedWaiting ? -1 : .zero
  }

  /// Delete from the keyboard; in Line, only ever on the line, never on the Mac.
  func typeDelete() {
    guard deletesOnMac || !words.buffer.unsent.isEmpty else {
      return
    }
    let waited = !words.buffer.unsent.isEmpty
    go { $0.deleteBackward() }
    words.deleted(waited: waited)
  }

  /// Whether what a key writes stays here, as what the on-screen keyboard types does, rather than going to the Mac as a
  /// key: in a line brought back to edit in Live, but for a Tab, which still takes the Mac's focus on to where that
  /// line is to go; over a picture paused with control to come back; and while controlling, as the rest of what a pause
  /// kept from the Mac, and in a password field to clear first as a pause cut the password short, but for a Delete,
  /// which clears it.
  ///
  /// - Parameter written: What the key writes.
  /// - Returns: Whether it stays here.
  func writesHere(_ written: WrittenPress) -> Bool {
    guard line || secret || commands || words.buffer.waiting.isEmpty else {
      return !written.isTab
    }
    return controlReturns
      || controlling
        && (secret
          ? words.hold.passwordCut && written.writing != .delete : words.hold.keepsRest(written.sent, at: elapsed()))
  }

  /// A key writes `written` here, as the on-screen keyboard would.
  func write(_ written: WrittenPress) {
    switch written.writing {
    case .text(let text): type(text)
    case .delete: typeDelete()
    case .nothing: typesOn(isRest: false)
    }
  }

  /// A hardware key went down where what it writes stays here (``writesHere(_:)``). While the on-screen keyboard's
  /// text input is up it writes the key itself.
  ///
  /// - Parameters:
  ///   - written: What the key writes.
  ///   - usage: The key's HID usage.
  /// - Returns: Whether the key goes on to the system.
  func writeHere(_ written: WrittenPress, by usage: Int) -> Bool {
    // As the picture is back what was typed over it goes as plain keys, which this one isn't: none of it goes then.
    if !written.isPlain {
      words.hold.aheadMoves(loses: false)
    }
    guard !typing else {
      lineKeys.insert(usage)
      return true
    }
    lineTaken.insert(usage)
    write(written)
    return false
  }

  /// The keyboard replaced `range` of its text with `text`.
  ///
  /// - Parameters:
  ///   - range: The range, in UTF-16 units of the keyboard's text.
  ///   - text: The new text.
  func typeReplacing(_ range: Range<Int>, with text: String) {
    guard !words.dropsWords else {
      return
    }
    // iOS may take its guess back for the final words just after one Delete, which isn't that Delete held.
    let deleting = keys.deleteRun.isRunning && (!words.hold.dictating || keys.deleteRun.calls > 1)
    // Words iOS adds to those dictated are said since, while a word typed by hand and completed is one that was there.
    let adds = words.hold.dictating && text.hasPrefix(words.buffer.text(in: range))
    go(isFix: range.lowerBound < words.buffer.length && !adds) { $0.replace(range, with: text, deleting: deleting) }
  }

  /// An input method composes `text`, with its own selection inside it.
  ///
  /// - Parameters:
  ///   - text: The composition; empty when it ends with nothing written.
  ///   - selected: The selection inside it.
  func compose(_ text: String, selected: Range<Int>) {
    // Once the rest is over the keyboard forgets it as the word is chosen: told so now, it could drop the word.
    if typesRest {
      typesOn(isRest: true)
    }
    words.buffer.mark(text, selected: selected)
    words.forgetMoveOnceEmpty()
    showTyped()
  }

  /// The composition is committed as it stands. A keyboard asks for it with nothing composed too, which types nothing.
  func commitComposing() {
    guard words.buffer.marked != nil else {
      return
    }
    go { $0.unmark() }
  }

  /// The keyboard moved its selection.
  ///
  /// - Parameter range: The selection, in UTF-16 units of its text.
  func selectTyped(_ range: Range<Int>) {
    words.buffer.select(range)
    showTyped()
  }

  /// Whether iOS listens to the person now, as the keyboard is dictation's.
  var listens: Bool {
    words.hold.dictating && dictationEnds == nil
  }

  /// Whether the person dictates. In Live the words go as they come, and iOS changes only those of them it gave the
  /// Mac; the last may come a while after the keyboard is the person's again (``DictatedText/phrase``), or until they
  /// type by hand.
  ///
  /// - Parameter dictating: Whether they do.
  func dictating(_ dictating: Bool) {
    guard dictating != listens else {
      return
    }
    guard dictating else {
      dictationEnds = after(DictatedText.phrase) { $0.dictationEnded() }
      return
    }
    dictationEnded()
    words.hold.dictating = true
  }

  // No more words come of the last dictation: what it still owes goes, and what comes next is typed or dictated anew.
  private func dictationEnded() {
    dictationEnds?.cancel()
    dictationEnds = nil
    words.dictationEnded()
    settleDictated()
  }

  /// Where the waiting text, or a word being chosen, goes on the Mac may have changed: it never goes by itself, and the
  /// strip says so until it is sent or cleared. A word composed in Live with nothing else waiting is kept apart once it
  /// is chosen instead, so what is typed after it still goes as typed.
  func typedMayMove() {
    guard !words.hold.moved, !words.buffer.unsent.isEmpty else {
      return
    }
    guard words.hold.holds || !words.buffer.waiting.isEmpty else {
      words.hold.wordMoved = true
      return
    }
    words.hold.moved = true
    showTyped()
  }

  /// The strip's Send: what waits goes with nothing held, then one Return with `returning`. Nothing goes, and the text
  /// stays as it is, while the picture is paused, a word is still being chosen in it, or it holds a line break, a tab
  /// or anything else that wouldn't go as the text it shows; the keyboard is told otherwise.
  ///
  /// - Parameter returning: Whether Return follows it.
  func sendTyped(returning: Bool) {
    guard controlling, TypingShown(words.buffer, words.hold).sends, !words.hold.isDoubled(at: elapsed()) else {
      return
    }
    let text = words.take(returned: returning, at: elapsed())
    plainly(deletes: 0, returning ? text + "\n" : text)
    haptics.feel(.lineSent)
    if returning || line {
      _ = words.buffer.forgetTail()
    }
    words.bringNext(at: elapsed())
    tellTyped()
    returnKeyboard()
  }

  /// ⌘Return on a keyboard while a line waits: Insert and Return, as the keyboard's Return inserts, only once the line
  /// is written for where it goes. Nothing goes while a word is still being chosen, the Mac's focus may have moved or
  /// the picture is paused, and the line stays as it is.
  func insertAndReturn() {
    guard words.buffer.marked == nil, !words.hold.moved else {
      return
    }
    sendTyped(returning: true)
  }

  /// The strip's Clear: what waits goes, sent nowhere.
  func clearTyped() {
    guard !words.hold.isDoubled(at: elapsed()) else {
      return
    }
    words.discard(at: elapsed())
    words.bringNext(at: elapsed())
    tellTyped()
    returnKeyboard()
  }

  // A keyboard that came only for what was said to be fixed goes, unless a line that waited its turn is back.
  private func returnKeyboard() {
    if keyboardLent, words.isEmpty {
      typing = false
    }
  }

  /// Live or Line picked on the strip, unless the tap was the second of a quick two on Discard.
  ///
  /// - Parameter line: Whether Line was picked.
  /// - Returns: Whether it was taken, to keep for the Mac.
  func choose(line: Bool) -> Bool {
    guard !words.hold.isDoubledChoice(at: elapsed()) else {
      return false
    }
    self.line = line
    return true
  }

  /// The tail empties, as what is before the Mac's caret may not be it any more, and the keyboard is told.
  ///
  /// - Parameters:
  ///   - gap: What comes, as what is dictated next begins after it: a key by hand unless said. Over a pause nothing
  ///     does, as all that is typed then goes together, or is kept apart as one.
  ///   - settling: Whether dictated words that wait for iOS to go on with them go before it, as they do unless it came
  ///     already.
  func forgetTail(_ gap: DictatedText.Gap = .key, settling: Bool = true) {
    if controlling, settling {
      settleDictated()
    }
    if words.buffer.forgetTail(words.hold.paused ? .pause : gap) {
      tellTyped()
    }
  }

  /// A silence just over a second pauses nothing, and what went over it is judged at its end, once what the Mac said
  /// meanwhile was heard: it is kept apart, as after a pause, only where something may have moved the Mac's focus, or
  /// the Mac types nothing that came late (``VisitInput/typesLate``). What a pause kept apart is joined after it as
  /// after another pause.
  func judgeSilence() {
    let ended = words.replies(late: visit?.repliesLate() == true)
    if ended, words.hold.joins || words.hold.movedJust(before: elapsed()) || visit?.typesLate() != true {
      pauseTyping(true)
    }
  }

  /// The picture paused or came back. What is typed in Live over it goes as it is back, in order, unless where it goes
  /// may have changed, control didn't come back with it, or the Mac lost what went just before the pause: then it is
  /// kept apart, with that and the rest of it still to be typed. What waits in the strip stays there, and says so if
  /// where it goes may have changed.
  func pauseTyping(_ paused: Bool) {
    guard paused != words.hold.paused else {
      return
    }
    guard !paused else {
      words.hold.pause(at: elapsed(), leaving: leaves)
      forgetTail(.pause, settling: false)
      return
    }
    settleDictated()
    if !controlling {
      words.hold.aheadMoves(loses: false)
    }
    let moved = words.hold.aheadMoved
    if visit?.typesLate() != true {
      words.hold.lateIsLost()
    }
    if words.hold.aheadMoved {
      typedMayMove()
    }
    let ahead = words.hold.resume(at: elapsed())
    if ahead.isEmpty {
      forgetTail(moved && !typesRest ? .move : .pause)
    }
    send(ahead)
  }

  /// What was typed in Live over the paused picture is let go, sent nowhere.
  func discardAhead() {
    words.discardAhead()
    tellTyped()
  }

  /// A line kept apart is let go, sent nowhere.
  ///
  /// - Parameter index: Which, oldest first.
  func discardAttempt(_ index: Int) {
    words.dropAttempt(index)
    tellTyped()
  }

  /// The text of a line kept apart comes back to edit, without its Return, unless the Mac's field is a password field:
  /// where it goes is checked again before it is sent. What is being written makes way for it and waits its turn, back
  /// as this one is sent or discarded, but not as it is deleted, when a held Delete would go on into it.
  ///
  /// - Parameter index: Which, oldest first.
  func editAttempt(_ index: Int) {
    guard !secret, words.hold.attempts.indices.contains(index) else {
      return
    }
    words.edit(index)
    tellTyped()
  }

  /// The visit ended: nothing typed waits for it.
  func endTyping() {
    typing = false
    line = false
    secret = false
    dictationEnded()
    focusTurn = nil
    words.end()
    tellTyped()
  }

  // The keyboard's call changes the text here, and what it sends goes to the Mac. A character typed by itself goes
  // through the shared Mac's own layout, checked first against the chords that would cut the person off; Return and Tab
  // pressed by themselves go as keys with the row's latches, each using up a once; Delete goes as one held Delete for a
  // run of calls, or alone with a once. Longer text and a fix of what was sent go with nothing held there, so no piece
  // of them becomes a shortcut, and leave the latches as they were. Over a paused picture all of it waits for it to be
  // back, but for a password, and the rest of what a pause kept from the Mac is kept from it too. A word chosen where
  // the Mac's focus may have moved from goes nowhere, kept apart, and so does text that can't go as it is: in Live it
  // never waits in the field, where all that is typed next would join it. A fix of what is kept apart, and the end of
  // a phrase dictated in it, change that however late they come.
  private func go(isFix: Bool = false, _ change: (inout TypingBuffer) -> [TypingBuffer.Sent]) {
    settleTalk?()
    typesOn(isRest: isFix || words.buffer.owes)
    let waited = !words.buffer.waiting.isEmpty
    let sent = change(&words.buffer)
    let time = elapsed()
    // With ⌘ or ⌃ down it is a command's key, and none of a password.
    let stays =
      secret && !commands
      ? words.hold.keepsPassword(sent, at: time) : words.hold.paused || words.hold.keepsRest(sent, at: time)
    guard !words.hold.wordMoved || words.buffer.marked != nil || typesRest else {
      wordChosen(sent)
      return
    }
    let refused =
      !words.hold.holds && !waited && words.buffer.marked == nil && TextSending.problem(words.buffer.waiting) != nil
    if refused {
      words.refuse()
    }
    words.forgetMoveOnceEmpty()
    if !secret, stays || controlling && !commands {
      words.hold.typed(sent, at: elapsed())
    }
    if refused || words.buffer.changedItself {
      tellTyped()
    } else {
      showTyped()
    }
    if controlling, !stays {
      send(sent)
    }
    if words.buffer.owes {
      settleLater()
    }
  }

  // Whether what is typed now is the rest of what a pause kept from the Mac.
  private var typesRest: Bool {
    words.hold.keepsRest(at: elapsed())
  }

  // Something is typed or composed. Once the rest of what a pause kept from the Mac is over, the keyboard forgets it: a
  // fix of it would delete something else there.
  private func typesOn(isRest: Bool) {
    let joined = words.hold.joins
    words.hold.typesOn(at: elapsed(), isRest: isRest)
    if joined, !words.hold.joins {
      forgetTail(.move, settling: false)
    }
  }

  // What is owed of the dictated words waits (``DictatedText/wait``): a change from its first, a phrase that goes whole
  // from its last.
  private func settleLater() {
    guard let dictated = words.buffer.dictated, dictated.whole || dictationSettles == nil else {
      return
    }
    dictationSettles?.cancel()
    dictationSettles = after(dictated.wait) { $0.settleDictated() }
  }

  private func after(_ wait: Duration, _ act: @escaping (StageInput) -> Void) -> Task<Void, Never> {
    let wait = clock.wait(wait)
    // Unstructured: waits for what iOS may still say; cancelled as that is awaited no more or the input goes.
    return Task { [weak self] in
      guard (try? await wait()) != nil, !Task.isCancelled, let self else {
        return
      }
      act(self)
    }
  }

  // The Mac gets what dictation still owes it, and once the dictation is over, what of it can't go is kept apart.
  private func settleDictated() {
    dictationSettles?.cancel()
    dictationSettles = nil
    if words.buffer.dictated != nil {
      go { $0.settleDictated() }
    }
  }

  private func send(_ typed: [TypingBuffer.Sent]) {
    for item in typed {
      switch item {
      case .typed(let character):
        if let code = CommittedText.key(character) {
          keys.typeKey(code)
        } else if let text = TypedText(String(character)) {
          go(text)
        }
      case .delete:
        pressing()
        keys.typeDelete()
      case .text(let text):
        plainly(deletes: 0, text)
      case .fix(let deletes, let text):
        plainly(deletes: deletes, text)
      }
    }
  }

  // The word whose place on the Mac may have changed was chosen, `sent` what of it would go, or it is composed no more.
  private func wordChosen(_ sent: [TypingBuffer.Sent] = []) {
    words.wordChosen(sent)
    tellTyped()
  }

  /// Whether ⌘ or ⌃ is down on the Mac from here, the row's latches among them: what is typed then is a command's key,
  /// which writes nothing.
  var commands: Bool {
    let down = macModifiers.union(keys.rowModifiers)
    return !down.isDisjoint(with: [.command, .control])
  }

  // Whether the keyboard's Delete goes on to the Mac once nothing here is left to delete: in Live, and in a password
  // field, of which nothing is kept here.
  private var deletesOnMac: Bool {
    !line || secret
  }

  // Text with nothing held on the Mac, after Switch Apps' ⌘ goes up.
  private func plainly(deletes: Int, _ text: String) {
    keys.row { $0.interrupt(held: $1) }
    let pressed = text.compactMap(CommittedText.key)
    keys.textGoes(pressing: Set(deletes > 0 ? pressed + [KeyCode.delete] : pressed))
    for message in TextSending.plainly(deletes: deletes, text, holding: macModifiers, keys: keys.heldCodes) {
      send(message)
    }
  }

  // One character: Switch Apps' ⌘ goes up first; then, unless the modifiers down would make it a chord that locks the
  // Mac or logs out of it, it goes, and a once is used up.
  private func go(_ text: TypedText) {
    keys.row { $0.interrupt(held: $1) }
    let down = pressing()
    if let cut = CommittedText.cutsOff(typing: text.text, with: down) {
      events.cutOff(cut, down)
      return
    }
    keys.textGoes(pressing: [])
    send(.text(text))
    keys.row { $0.use(held: $1) }
  }

  // A key is pressed on the Mac, with the modifiers down there and the row's latches. With one of them down the Mac
  // takes it as a shortcut, which may type something else there or nothing, so what was sent no longer says what is
  // there.
  @discardableResult
  private func pressing() -> Modifiers {
    let down = macModifiers.union(keys.rowModifiers)
    if !down.isDisjoint(with: .chord) {
      forgetTail()
    }
    return down
  }

  /// What the strip shows, said only as it changes.
  func showTyped() {
    let shown = TypingShown(
      words.buffer,
      words.hold,
      keyboardUp: typing && (controlling || controlReturns),
      pauseShows: chrome?.reconnecting != nil
    )
    if shown != typed {
      typed = shown
    }
  }

  // Line or a password field began or ended: the tail typed before is forgotten, a word the password field ended is
  // kept apart, the strip shows the change, and the stage asks the keyboard again for how it types.
  func typingChanged() {
    forgetTail()
    if words.hold.wordMoved, words.buffer.marked == nil {
      wordChosen()
    }
    showTyped()
    for follower in followers.values {
      follower.keysChanged()
    }
  }

  // The text changed by itself: the keyboard reads it again once its call has returned, and the strip shows it.
  private func tellTyped() {
    showTyped()
    for follower in followers.values {
      follower.typedChanged()
    }
  }
}
