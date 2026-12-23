import EchoFront

/// What the Mac has of the text dictated in Live. iOS types its guess at a sentence, puts a longer one in its place
/// again and again, and at the end takes that back and types the final words. The Mac gets only what differs: what is
/// added goes at once, and a change waits for the rest of it, then goes as one fix. What was typed before the dictation
/// never changes on the Mac, nor what went before its caret may have moved: from then on only what is said next goes.
/// At another place, as after a click, nothing said before it goes however iOS ends it, and the next word has no space
/// before it. Pure.
nonisolated struct DictatedText: Equatable {
  /// How long a change waits for the rest of it: iOS types a sentence's final words up to 5 ms after it takes the guess
  /// back, and changes a guess again 17 to 50 ms after the last change, as measured on iOS 26.5 and 27.0 in the iPhone
  /// simulator with made-up results.
  static let settling = Duration.milliseconds(100)
  /// How long iOS may still go on with a phrase it changes no more: where phrases go whole they go after it, and a
  /// dictation's last words may come for as long once the keyboard is the person's again. A starting value, not
  /// measured on a device.
  static let phrase = Duration.seconds(1)

  /// Whether each phrase goes once, as iOS is done with it, and never changes on the Mac: where the focus there is on
  /// no text, as on a list of messages, a Delete throws one of them away.
  var whole: Bool {
    didSet {
      if whole {
        freeze()
      }
    }
  }
  // How the keyboard's text starts, of which nothing changes on the Mac.
  private var kept: String
  // What the Mac has after it.
  private var onMac: String
  /// The rest of the keyboard's text, from the first character on that can't go as text, as a line break in a guess:
  /// none of it went.
  private(set) var refused = ""
  // Whether iOS took words back, so what it types next are its final ones for them.
  private var tookBack = false
  // Whether what is kept is no longer known to be there before the Mac's caret.
  private var moved = false
  // Whether the Mac's caret is at another place than what is kept.
  private var elsewhere = false
  // Whether what is kept is all of the place before, so what iOS still adds to its last word is too.
  private var grows = false
  // Whether text that hadn't gone waited as the Mac's caret may have moved: it presses no key where that is now.
  private var stays = false

  /// A dictation begins, or once it is over, the text it left.
  ///
  /// - Parameters:
  ///   - typed: The keyboard's text before it, which it never changes on the Mac.
  ///   - onMac: What the Mac has after that, which may still change.
  ///   - whole: Whether each phrase goes once, as iOS is done with it.
  init(after typed: String, onMac: String = "", whole: Bool = false) {
    kept = typed
    self.onMac = onMac
    self.whole = whole
  }

  /// What is known to be there before the Mac's caret.
  var tail: String {
    moved ? onMac : kept + onMac
  }

  /// How long what is owed waits for iOS to go on with it.
  var wait: Duration {
    whole ? Self.phrase : Self.settling
  }

  /// Whether something waits for iOS to go on with the keyboard's `text`: the final words for some it took back, a fix
  /// of what the Mac has that is no longer in it, or a phrase that goes whole.
  func owes(_ text: String) -> Bool {
    guard !tookBack, !whole else {
      return tookBack || String(text.dropFirst(start(in: text))) != refused
    }
    return !onMac.isEmpty && !text.hasPrefix(kept + onMac)
  }

  /// iOS typed `words` at the end, or the person a key by hand. A line break or tab among them is pressed, as iOS types
  /// final words so and never a changed guess. At another place, what is typed after all that was said before it begins
  /// there, and iOS's final words for some of that, which it took back, were said before it too.
  ///
  /// - Parameters:
  ///   - words: What was typed.
  ///   - text: The keyboard's text before it.
  /// - Returns: What goes to the Mac.
  mutating func type(_ words: String, after text: String) -> [TypingBuffer.Sent] {
    let now = text + words
    // iOS may type a space by itself before the final words.
    let final = tookBack && words != " "
    tookBack = tookBack && !final
    let begins = text.hasPrefix(kept)
    if elsewhere, onMac.isEmpty, !stays, begins || final {
      kept = begins ? text : now
      grows = false
    }
    // Where phrases go whole only a key by itself, as one pressed by hand, goes before the final words.
    let pressed = words.contains { CommittedText.key($0) != nil } && (!whole || words.count == 1)
    if pressed || whole && final {
      return press(now)
    }
    return owes(now) ? [] : settle(now)
  }

  /// iOS put other words in place of some of the keyboard's, or took some back.
  ///
  /// - Parameters:
  ///   - text: The keyboard's text now.
  ///   - takesBack: Whether nothing is in their place.
  /// - Returns: What goes to the Mac.
  mutating func change(to text: String, takesBack: Bool) -> [TypingBuffer.Sent] {
    tookBack = takesBack
    return owes(text) ? [] : settle(text)
  }

  /// The Mac gets what differs from the keyboard's text: the Deletes that take all from the first character that does
  /// (``MacDelete``), then the text from there on.
  ///
  /// - Parameter text: The keyboard's text.
  /// - Returns: What goes to the Mac.
  mutating func settle(_ text: String) -> [TypingBuffer.Sent] {
    tookBack = false
    let start = start(in: text)
    let rest = text.dropFirst(start)
    moved = moved || !text.hasPrefix(kept)
    // A guess taken back says nothing of what is kept, which the final words are still to be told from.
    if !rest.isEmpty {
      kept = String(text.prefix(start))
    }
    let same = zip(onMac, rest)
      .prefix { $0 == $1 }
      .count
    let deletes = MacDelete.count(onMac.dropFirst(same))
    let added = rest.dropFirst(same)
      .prefix { TextSending.problem(String($0)) == nil }
    onMac = String(rest.prefix(same) + added)
    refused = String(rest.dropFirst(onMac.count))
    grows = grows && onMac.isEmpty
    if whole {
      freeze()
    }
    return deletes == 0 && added.isEmpty ? [] : [.fix(deletes: deletes, text: String(added))]
  }

  /// What was said is final, or the dictation over: the Mac gets all it is owed, a line break or tab pressed in its
  /// place among the words, and nothing before that changes any more, as the Mac's line or field is a new one. Where
  /// iOS takes it back and types it again it is the same press.
  ///
  /// - Parameter text: The keyboard's text.
  /// - Returns: What goes to the Mac.
  mutating func press(_ text: String) -> [TypingBuffer.Sent] {
    var sent = settle(text)
    while !stays, let key = refused.first, CommittedText.key(key) != nil {
      freeze()
      kept.append(key)
      sent += [.typed(key)] + settle(text)
    }
    return sent
  }

  /// The Mac's caret may have moved: nothing that went changes any more.
  ///
  /// - Parameter elsewhere: Whether what is said next goes to another place, as after a click; not over a pause.
  mutating func keep(elsewhere: Bool) {
    freeze()
    if elsewhere {
      self.elsewhere = true
      grows = true
    }
    stays = stays || !refused.isEmpty
  }

  // Nothing that went changes any more.
  private mutating func freeze() {
    elsewhere = elsewhere && onMac.isEmpty
    kept += onMac
    onMac = ""
    moved = true
  }

  // Where what is said next begins in `text`: at another place, after the spaces that part it from what is kept.
  private func start(in text: String) -> Int {
    let known = known(in: text)
    let spaces = text.dropFirst(known)
      .prefix { $0 == " " }
    return elsewhere ? known + spaces.count : known
  }

  // How much of `text` says what is kept, however iOS changed it since: of its starts up to where a word begins, the
  // one that differs least, and the longest of several, so nothing that went goes again and no part of a word goes.
  private func known(in text: String) -> Int {
    let same = zip(kept, text)
      .prefix { $0 == $1 }
      .count
    guard same < kept.count || grows && kept.last?.isWhitespace == false else {
      return same
    }
    let now = Array(text.dropFirst(same))
    // What another character changed into each costs: a line break is never one changed, but one more.
    let changed = now.map { CommittedText.key($0) == nil ? 1 : 2 }
    // How many characters each start of `now` differs in from as much of what is kept as was gone through.
    var differs = Array(0...now.count)
    for character in kept.dropFirst(same) {
      var corner = differs[0]
      differs[0] += 1
      for (index, other) in now.enumerated() {
        let replaced = corner + (character == other ? 0 : changed[index])
        corner = differs[index + 1]
        differs[index + 1] = min(replaced, differs[index] + 1, corner + 1)
      }
    }
    let ends = now.indices.filter { Self.beginsWord(at: $0, in: now) } + [now.count]
    let least = ends.map { differs[$0] }
      .min()
    return same + (ends.last { differs[$0] == least } ?? now.count)
  }

  // Whether a new word may begin there: at a space, after a line break, or at an ideograph, which needs neither.
  private static func beginsWord(at index: Int, in text: [Character]) -> Bool {
    text[index].isWhitespace || index > 0 && text[index - 1].isNewline
      || text[index].unicodeScalars.contains { $0.properties.isIdeographic }
  }
}
