import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The keys row's tips and the strip of typed text over it; its keys as they show are ``KeyRowCapPresenter``'s. Pure.
nonisolated enum KeyRowPresenter {
  /// The tip about pasting without being asked.
  static let pasteTip = KeyRowTip(
    NoteCardState(
      title: KeyRowWords.pasteTipTitle,
      words: KeyRowWords.pasteTip,
      action: MobileWords.openSettings,
      close: KeyRowWords.closeTip
    ),
    isAdvice: true
  )

  /// The tip when the row's Paste sent nothing: why, and, unless the person can allow the read in Settings, the button
  /// that pastes what the Mac's own clipboard holds instead.
  ///
  /// - Parameters:
  ///   - miss: Why nothing went.
  ///   - here: This device.
  ///   - mac: The Mac's name.
  /// - Returns: The tip.
  static func pasteMissedTip(_ miss: PasteMiss, here: Here, mac: String) -> KeyRowTip {
    var note = NoteCardState(
      title: ViewerWords.notPasted,
      words: ViewerWords.pasteMissed(miss, here: here, mac: mac),
      action: KeyRowWords.pasteFrom(mac),
      close: KeyRowWords.closeTip
    )
    guard miss != .unreadable else {
      note.action = MobileWords.openSettings
      return KeyRowTip(note)
    }
    return KeyRowTip(note, action: .pasteMacCopy)
  }

  /// The tip when the row's Paste sent nothing, as what was typed just before it may not have reached the Mac.
  ///
  /// - Parameter mac: The Mac's name.
  /// - Returns: The tip.
  static func pasteAfterKeptTip(mac: String) -> KeyRowTip {
    KeyRowTip(
      NoteCardState(
        title: ViewerWords.notPasted,
        words: KeyRowWords.pasteAfterKept(mac),
        close: KeyRowWords.closeTip
      )
    )
  }

  /// The tip that says the middle's keys scroll, where Reduce Motion stops their slide.
  static let scrollTip = KeyRowTip(NoteCardState(words: KeyRowWords.scrollTip), isAdvice: true)

  /// The tip that says the arrows are slid on, where a tap on them pressed none.
  static let arrowsTip = KeyRowTip(NoteCardState(words: KeyRowWords.arrowsTip), isAdvice: true)

  /// The tip when a character typed wasn't sent, as with the modifiers on it would lock the Mac or log out of it.
  ///
  /// - Parameters:
  ///   - cut: What it would have done.
  ///   - modifiers: The modifiers on.
  ///   - mac: The Mac's name.
  /// - Returns: The tip.
  static func cutOffTip(_ cut: CutOff, modifiers: Modifiers, mac: String) -> KeyRowTip {
    let keys = KeyCharacters.symbols(modifiers.intersection(.chord))
    return KeyRowTip(
      NoteCardState(title: KeyRowWords.notSent, words: KeyRowWords.cutOff(cut, keys: keys, mac: mac))
    )
  }

  // What VoiceOver reads for the row's two circles.
  private static func names(_ typed: TypingShown) -> (send: String, sendAndReturn: String) {
    if typed.note == .moved {
      return (KeyRowWords.insertHere, KeyRowWords.insertHereAndReturn)
    }
    return typed.said
      ? (TalkWords.send, TalkWords.sendAndReturn)
      : (KeyRowWords.insert, KeyRowWords.insertAndReturn)
  }

  /// The typing row over the keys row: what waits, a line break or tab in it shown by its symbol, an input method's
  /// composition, the caret while the keyboard writes there, and the note, in the Mac's name, or what to remove before
  /// it can go; only while text is held or the keyboard is up, and a send that may not have reached the Mac stays in
  /// reach, apart, to edit again or discard, as do text typed in Live that can't go as it is, with what to remove, and
  /// what was typed over a paused picture, to discard. Its two circles are Insert and Insert and Return whether a line
  /// was written or words were spoken, one set of words for both, and they send only while input goes to the Mac.
  /// While the Mac's field is a password field, what is held is hidden, which the note says, and none of it sends;
  /// with nothing held the row goes, as a password goes as it is typed, but for one a pause cut short, which the note
  /// says to type again. What was said, back to fix, goes by Send, as while the person talked. Live · Line comes with
  /// the keyboard only with Line Typing on, and leads the row while nothing is written; a line written before it was
  /// turned off stays in Line till it goes or is discarded. Otherwise typing is Live, with no field, and the row shows
  /// only for what waits.
  ///
  /// - Parameters:
  ///   - typed: What the row shows of what is typed.
  ///   - mac: The Mac's name.
  ///   - sending: Whether input goes to the Mac now.
  ///   - offersLine: Whether Line Typing is on, so Live · Line shows over the keyboard.
  /// - Returns: The row; nil while it doesn't show.
  static func strip(_ typed: TypingShown, mac: String, sending: Bool, offersLine: Bool) -> TypingStripState? {
    let offers = typed.keyboardUp && !typed.secret && (offersLine || typed.line)
    guard typed.holds || offers else {
      return nil
    }
    let (send, sendAndReturn) = names(typed)
    guard !typed.secret else {
      return TypingStripState(
        waiting: "",
        composing: "",
        note: typed.passwordCut ? KeyRowWords.passwordCut(mac) : KeyRowWords.typedHidden(mac),
        send: send,
        sendAndReturn: sendAndReturn,
        canSend: false,
        discard: KeyRowWords.discard
      )
    }
    let note: String? =
      switch (typed.note, typed.problem) {
      case (.paused, _): KeyRowWords.typingPaused
      case (_, let problem?): KeyRowWords.draftProblem(problem)
      case (.moved, nil): KeyRowWords.typedMoved(mac)
      case (nil, nil): nil
      }
    let line = typed.line && typed.keyboardUp
    let modes = TypingStripModes(
      label: KeyRowWords.typingMode,
      live: KeyRowWords.live,
      line: KeyRowWords.line,
      lineOn: typed.line
    )
    let waiting = typed.beforeComposing + typed.composing + typed.afterComposing
    return TypingStripState(
      waiting: shown(typed.beforeComposing),
      composing: typed.composing,
      after: shown(typed.afterComposing),
      note: note,
      send: send,
      sendAndReturn: sendAndReturn,
      canSend: typed.sends && sending,
      attempts: kept(typed.attempts, mac: mac, sending: sending && !typed.drafts),
      ahead: ahead(typed.ahead),
      bringsBack: KeyRowWords.bringsBack,
      discard: KeyRowWords.discard,
      modes: offers ? modes : nil,
      placeholder: line ? KeyRowWords.linePlaceholder(mac) : "",
      caret: typed.keyboardUp ? min(typed.caret ?? waiting.count, waiting.count) : nil,
      selected: typed.keyboardUp ? typed.selected : nil,
      said: typed.said
    )
  }

  // The lines kept apart: the sends that may not have reached the Mac, then the text that can't go as it is, then those
  // that wait their turn, the one that comes back next first, with what they are said once over each part. Words said
  // and cut short can be sent there while anything can.
  private static func kept(_ attempts: [HeldText.Attempt], mac: String, sending: Bool) -> [TypingStripAttempt] {
    var above: String?
    return HeldText.Attempt.Reason.allCases
      .flatMap { reason in
        let part = attempts.indices.filter { attempts[$0].reason == reason }
        return reason == .waits ? part.reversed() : part
      }
      .map { index in
        let heading = heading(attempts[index], mac: mac)
        defer {
          above = heading
        }
        var line = line(attempts[index], id: index, heading: heading == above ? nil : heading)
        line.send = sending && attempts[index].reason == .unsent ? TalkWords.send : nil
        return line
      }
  }

  // What a line kept apart is.
  private static func heading(_ attempt: HeldText.Attempt, mac: String) -> String? {
    switch attempt.reason {
    case .uncertain: KeyRowWords.mayNotHaveReached(mac)
    case .refused:
      TextSending.problem(attempt.text)
        .map(KeyRowWords.draftProblem)
    case .unsent: KeyRowWords.notSentYet
    case .waits: KeyRowWords.comesBackNext
    }
  }

  // What was typed over a picture paused for long, said to be unsent; nil for nothing.
  private static func ahead(_ ahead: HeldText.Attempt?) -> TypingStripAttempt? {
    ahead.map { line($0, id: .zero, heading: KeyRowWords.notSentYet) }
  }

  // A line above the row, what may be a password in it as dots, and keys alone as their signs.
  private static func line(_ attempt: HeldText.Attempt, id: Int, heading: String?) -> TypingStripAttempt {
    let text = shown(attempt.shown)
    let signs = String(text.map { $0.isWhitespace ? "␣" : $0 })
    let names = signs.compactMap { keys[$0] }
    return TypingStripAttempt(
      id: id,
      text: attempt.isKeys ? signs : text,
      heading: heading,
      returned: attempt.returned ? KeyRowWords.returnAskedFor : nil,
      hidden: hidden(attempt),
      keys: attempt.isKeys ? names.joined(separator: ", ") : nil
    )
  }

  // What VoiceOver reads for each key's sign.
  private static let keys: [Character: String] = [
    "↵": KeyRowKeyWords.returnKey, "⇥": KeyRowKeyWords.tab, "␣": KeyRowKeyWords.space, "⌫": KeyRowKeyWords.delete,
  ]

  // What VoiceOver reads for a line with dots: what shows before them, and why the rest doesn't; nil for one with none.
  private static func hidden(_ attempt: HeldText.Attempt) -> String? {
    guard attempt.hides else {
      return nil
    }
    let same = zip(attempt.text, attempt.shown)
      .prefix { $0 == $1 }
    let before = shown(String(same.map(\.0)))
    return before.isEmpty ? KeyRowWords.mayBePassword : KeyRowWords.restMayBePassword(after: before)
  }

  // The strip's text with the keys it holds made visible on one line: a line break as ↵, a tab as ⇥, Deletes as ⌫.
  private static func shown(_ waiting: String) -> String {
    String(
      waiting.map { character -> Character in
        switch CommittedText.key(character) {
        case KeyCode.returnKey: "↵"
        case KeyCode.tab: "⇥"
        default: character == TypedAhead.deletes ? "⌫" : character
        }
      }
    )
  }
}
