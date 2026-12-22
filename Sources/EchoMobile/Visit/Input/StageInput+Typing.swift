import EchoFront
import EchoUI
import EchoWire

extension StageInput {
  /// The keys row's Keyboard key: the on-screen keyboard comes while controlling, or while paused with control to come
  /// back, or goes.
  func toggleKeyboard() {
    fieldKeyboard.personChose()
    typing = !typing && (controlling || chrome?.controlReturns == true)
  }

  /// The on-screen keyboard went by its own key, or its text input stopped taking the keys: the person's own hide
  /// only while it was still asked for.
  func keyboardHidden() {
    if typing {
      fieldKeyboard.personChose()
    }
    typing = false
  }

  /// Committed text from the keyboard, at its selection or in place of what an input method composed; dropped while
  /// the dictation control stopped during still gives words.
  ///
  /// - Parameter text: The text.
  func type(_ text: String) {
    guard !(dropsDictation && hold.dictating) else {
      return
    }
    // Q while Switch Apps is held quits the app picked in the Mac's switcher, and is never text here.
    if text.lowercased() == "q", keys.quitPicked() {
      return
    }
    // In Line the keyboard's Return inserts the line, with no Return on the Mac, and only where it was written for.
    if line, !secret, text.count == 1, let character = text.first,
      CommittedText.key(character) == KeyCode.returnKey
    {
      if buffer.marked == nil, hold.note == nil {
        sendTyped(returning: false)
      }
      return
    }
    go(buffer.insert(text))
  }

  /// Text written into Line's line as it is, line breaks and all, as a paste writes it.
  ///
  /// - Parameter text: The text.
  func writeLine(_ text: String) {
    go(buffer.insert(text))
  }

  /// Where the keyboard's text starts, in units of the text here. While its Delete goes to the Mac, one unit before,
  /// standing for the Mac's own text before its caret, which was never typed here: the keyboard repeats a held Delete
  /// only while its caret isn't at the text's start, and stops it after the first Delete otherwise, so a held Delete
  /// would stop as soon as nothing typed here is left. At the start otherwise, and just after a Delete took the last
  /// of the text waiting here, so that held Delete stops there.
  var keyboardStart: Int {
    controlling && deletesOnMac && !emptiedWaiting ? -1 : .zero
  }

  /// Delete from the keyboard; in Line, only ever on the line, never on the Mac.
  func typeDelete() {
    guard deletesOnMac || !buffer.unsent.isEmpty else {
      return
    }
    let waited = !buffer.unsent.isEmpty
    go(buffer.deleteBackward())
    emptiedWaiting = waited && buffer.unsent.isEmpty
  }

  /// The keyboard replaced `range` of its text with `text`.
  ///
  /// - Parameters:
  ///   - range: The range, in UTF-16 units of the keyboard's text.
  ///   - text: The new text.
  func typeReplacing(_ range: Range<Int>, with text: String) {
    guard !(dropsDictation && hold.dictating) else {
      return
    }
    go(buffer.replace(range, with: text, deleting: keys.deleteRun.isRunning))
  }

  /// An input method composes `text`, with its own selection inside it.
  ///
  /// - Parameters:
  ///   - text: The composition; empty when it ends with nothing written.
  ///   - selected: The selection inside it.
  func compose(_ text: String, selected: Range<Int>) {
    buffer.mark(text, selected: selected)
    forgetMoveOnceEmpty()
    showTyped()
  }

  /// The composition is committed as it stands.
  func commitComposing() {
    go(buffer.unmark())
  }

  /// The keyboard moved its selection.
  ///
  /// - Parameter range: The selection, in UTF-16 units of its text.
  func selectTyped(_ range: Range<Int>) {
    buffer.select(range)
    showTyped()
  }

  /// Whether the person dictates, whose words wait in the strip until Send and never fix what was sent.
  ///
  /// - Parameter dictating: Whether they do.
  func dictating(_ dictating: Bool) {
    hold.dictating = dictating
    if dictating {
      forgetTail()
    } else {
      dropsDictation = false
    }
  }

  /// Where the waiting text, or a word being chosen, goes on the Mac may have changed: it never goes by itself, and the
  /// strip says so until it is sent or cleared.
  func typedMayMove() {
    guard !hold.moved, !buffer.unsent.isEmpty else {
      return
    }
    hold.moved = true
    showTyped()
  }

  /// The strip's Send: what waits goes with nothing held, then one Return with `returning`. Nothing goes, and the text
  /// stays as it is, while the picture is paused, a word is still being chosen in it, or it holds a line break, a tab
  /// or anything else that wouldn't go as the text it shows; the keyboard is told otherwise.
  ///
  /// - Parameter returning: Whether Return follows it.
  func sendTyped(returning: Bool) {
    guard controlling, TypingShown(buffer, hold).sends, !hold.isDoubled(at: elapsed()) else {
      return
    }
    let text = buffer.take()
    hold.sent(text, returned: returning, at: elapsed())
    if buffer.unsent.isEmpty {
      hold.cleared()
    }
    plainly(deletes: 0, returning ? text + "\n" : text)
    haptics.feel(.lineSent)
    if returning || line {
      _ = buffer.forgetTail()
    }
    bringNext()
    tellTyped()
  }

  /// ⌘Return on a keyboard while a line waits: Insert and Return, as the keyboard's Return inserts, only once the line
  /// is written for where it goes. Nothing goes while a word is still being chosen, the Mac's focus may have moved or
  /// the picture is paused, and the line stays as it is.
  func insertAndReturn() {
    guard buffer.marked == nil, hold.note == nil else {
      return
    }
    sendTyped(returning: true)
  }

  /// The strip's Clear: what waits goes, sent nowhere.
  func clearTyped() {
    guard !hold.isDoubled(at: elapsed()) else {
      return
    }
    buffer.clear()
    hold.discarded(at: elapsed())
    bringNext()
    tellTyped()
  }

  /// Live or Line picked on the strip, unless the tap was the second of a quick two on Discard.
  ///
  /// - Parameter line: Whether Line was picked.
  /// - Returns: Whether it was taken, to keep for the Mac.
  func choose(line: Bool) -> Bool {
    guard !hold.isDoubledChoice(at: elapsed()) else {
      return false
    }
    self.line = line
    return true
  }

  // The field was sent or discarded: the line that waited its turn is back in it. What is still being dictated was for
  // the one before, and never goes into it.
  private func bringNext() {
    guard buffer.unsent.isEmpty, !secret, let next = hold.bringNext(at: elapsed()) else {
      return
    }
    buffer.putBack(next.text)
    dropsDictation = hold.dictating
  }

  /// The tail empties, as the Mac's caret may have moved, and the keyboard is told.
  func forgetTail() {
    if buffer.forgetTail() {
      tellTyped()
    }
  }

  /// The picture paused or came back: while paused committed text waits, and what the strip sent just before is kept
  /// apart as uncertain, never joining what is typed; nothing goes by itself after.
  func pauseTyping(_ paused: Bool) {
    guard paused != hold.paused else {
      return
    }
    if paused {
      typedMayMove()
      hold.pause(at: elapsed())
      _ = buffer.forgetTail()
    } else {
      hold.resume()
    }
    tellTyped()
  }

  /// An uncertain send, or a line that waits its turn, is let go, sent nowhere.
  ///
  /// - Parameter index: Which, oldest first.
  func discardAttempt(_ index: Int) {
    hold.dropAttempt(index)
    tellTyped()
  }

  /// An uncertain send's text comes back to edit, without its Return, unless the Mac's field is a password field: where
  /// it goes is checked again before it is sent. What is being written makes way for it and waits its turn, back as
  /// this one is sent or discarded, but not as it is deleted, when a held Delete would go on into it; a line that
  /// waits comes back the same way.
  ///
  /// - Parameter index: Which, oldest first.
  func editAttempt(_ index: Int) {
    guard !secret, hold.attempts.indices.contains(index) else {
      return
    }
    if !buffer.unsent.isEmpty {
      hold.putAside(buffer.unsent)
      buffer.clear()
    }
    guard let attempt = hold.bring(index) else {
      return
    }
    buffer.putBack(attempt.text)
    dropsDictation = hold.dictating
    tellTyped()
  }

  /// The visit ended: nothing typed waits for it.
  func endTyping() {
    typing = false
    line = false
    secret = false
    dropsDictation = false
    focusTurn = nil
    hold = HeldText()
    buffer = TypingBuffer()
    emptiedWaiting = false
    tellTyped()
  }

  // What the keyboard's call sends goes to the Mac. A character typed by itself goes through the shared Mac's own
  // layout, checked first against the chords that would cut the person off; Return and Tab pressed by themselves go as
  // keys with the row's latches, each using up a once; Delete goes as one held Delete for a run of calls, or alone with
  // a once. Longer text and a fix of what was sent go with nothing held there, so no piece of them becomes a shortcut,
  // and leave the latches as they were.
  private func go(_ sent: [TypingBuffer.Sent]) {
    forgetMoveOnceEmpty()
    if buffer.changedItself {
      tellTyped()
    } else {
      showTyped()
    }
    guard controlling else {
      return
    }
    for item in sent {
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

  // Once nothing waits and nothing is being composed, no text is left to go where the Mac's focus may have moved: the
  // strip's note goes, and what is typed next goes as typed.
  private func forgetMoveOnceEmpty() {
    if hold.moved, buffer.unsent.isEmpty, buffer.marked == nil {
      hold.cleared()
    }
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
    let shown = TypingShown(buffer, hold, keyboardUp: typing && controlling)
    if shown != typed {
      typed = shown
    }
  }

  // Line or a password field began or ended: the tail typed before is forgotten, the strip shows the change, and the
  // stage asks the keyboard again for how it types.
  func typingChanged() {
    forgetTail()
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
