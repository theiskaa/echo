import EchoFront

/// What the Mac has of the text dictated in Live. iOS types its guess at a sentence, puts a longer one in its place
/// again and again, and at the end takes that back and types the final words. The Mac gets only what differs: what is
/// added goes at once, and a change waits for the rest of it, then goes as one fix. What was typed before the dictation
/// never changes on the Mac, nor what went before its caret may have moved: from then on only what is said next goes.
/// Pure.
nonisolated struct DictatedText: Equatable {
  /// How long a change waits for the rest of it: iOS types a sentence's final words up to 5 ms after it takes the guess
  /// back, and changes a guess again 17 to 50 ms after the last change, as measured on iOS 26.5 and 27.0 in the iPhone
  /// simulator with made-up results.
  static let settling = Duration.milliseconds(100)

  // How the keyboard's text starts, of which nothing changes on the Mac.
  private var kept: String
  // What the Mac has after it.
  private var onMac: String
  /// The rest of the keyboard's text, from the first character on that can't go as text, as a line break in a guess:
  /// none of it went.
  private(set) var refused = ""
  // Whether what is kept is no longer known to be there before the Mac's caret.
  private var moved = false
  // Whether text that hadn't gone waited as the Mac's caret may have moved: it presses no key where that is now.
  private var stays = false

  /// A dictation begins, or once it is over, the text it left.
  ///
  /// - Parameters:
  ///   - typed: The keyboard's text before it, which it never changes on the Mac.
  ///   - onMac: What the Mac has after that, which may still change.
  init(after typed: String, onMac: String = "") {
    kept = typed
    self.onMac = onMac
  }

  /// What is known to be there before the Mac's caret.
  var tail: String {
    moved ? onMac : kept + onMac
  }

  /// Whether some of what the Mac has is no longer in the keyboard's `text`, so a fix is to go once it is whole.
  func owes(_ text: String) -> Bool {
    !onMac.isEmpty && !text.hasPrefix(kept + onMac)
  }

  /// Whether iOS took back or changed some of what is kept, so what it types next may be that again.
  func changes(_ text: String) -> Bool {
    !text.hasPrefix(kept)
  }

  /// The Mac gets what differs from the keyboard's text: the Deletes that take all from the first character that does
  /// (``MacDelete``), then the text from there on.
  ///
  /// - Parameter text: The keyboard's text.
  /// - Returns: What goes to the Mac.
  mutating func settle(_ text: String) -> [TypingBuffer.Sent] {
    let start = known(in: text)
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
    return deletes == 0 && added.isEmpty ? [] : [.fix(deletes: deletes, text: String(added))]
  }

  /// iOS typed the end of the keyboard's `text`, as it types final words and never a changed guess, or the dictation is
  /// over: a line break or tab said there is pressed, in its place among the words, and nothing before it changes any
  /// more, as the Mac's line or field is a new one. Where iOS took it back and types it again it is the same press.
  ///
  /// - Parameter text: The keyboard's text.
  /// - Returns: What goes to the Mac.
  mutating func type(_ text: String) -> [TypingBuffer.Sent] {
    var sent = settle(text)
    while !stays, let key = refused.first, CommittedText.key(key) != nil {
      kept += onMac + String(key)
      onMac = ""
      moved = true
      sent += [.typed(key)] + settle(text)
    }
    return sent
  }

  /// The Mac's caret may have moved: nothing that went changes any more.
  mutating func keep() {
    kept += onMac
    onMac = ""
    moved = true
    stays = stays || !refused.isEmpty
  }

  // How much of `text` says what is kept, however iOS changed it since: of its starts up to where a word begins, the
  // one that differs least, and the longest of several, so nothing that went goes again and no part of a word goes.
  private func known(in text: String) -> Int {
    guard !text.hasPrefix(kept) else {
      return kept.count
    }
    let same = zip(kept, text)
      .prefix { $0 == $1 }
      .count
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
    let ends = now.indices.filter { Self.beginsWord(now[$0]) } + [now.count]
    let least = ends.map { differs[$0] }
      .min()
    return same + (ends.last { differs[$0] == least } ?? now.count)
  }

  // Whether a new word may begin there: at a space, or at an ideograph, which is written with none before it.
  private static func beginsWord(_ character: Character) -> Bool {
    character.isWhitespace || character.unicodeScalars.contains { $0.properties.isIdeographic }
  }
}
