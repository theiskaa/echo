import EchoFront
import Foundation

/// What the Mac has of the text dictated in Live. iOS types its guess at a sentence, puts a longer one in its place
/// again and again, and at the end takes that back and types the final words. The Mac gets only what differs: what is
/// added goes at once, and a change waits for the rest of it, then goes as one fix. What was typed before the dictation
/// never changes on the Mac, nor what went before anything done there by hand, a pause or a move of its focus: however
/// iOS changes its own text of that, only the words after it go, once, and what came between says how they begin
/// (``Gap``). Pure.
nonisolated struct DictatedText: Equatable {
  /// What came between what was said and what is said next.
  enum Gap: Comparable {
    /// Nothing that touched the Mac's text, as a pause or a modifier alone: all that iOS adds goes, the rest of a word
    /// too.
    case pause
    /// A key by hand where the Mac's caret is, as Delete, a letter or a shortcut: only a new word goes, with the space
    /// before it.
    case key
    /// The Mac's caret went to another place, as with a click or Return: only a new word goes, with no space before it.
    case move

    // The keys that take the Mac's caret along, or part words themselves.
    private static let movesCaret = KeyCode.arrows.union([
      KeyCode.space, KeyCode.returnKey, KeyCode.enter, KeyCode.tab, KeyCode.home, KeyCode.end, KeyCode.pageUp,
      KeyCode.pageDown,
    ])

    /// What a key straight to the Mac leaves there, from a hardware keyboard or the keys row.
    ///
    /// - Parameter code: The key.
    init(after code: UInt16) {
      self = KeyCode.isModifier(code) ? .pause : Self.movesCaret.contains(code) ? .move : .key
    }
  }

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
  /// Whether iOS took words back, so what it types next are its final ones for them.
  private(set) var tookBack = false
  // Whether what is kept is no longer known to be there before the Mac's caret.
  private var moved = false
  // What came between what is kept and what is after it.
  private var gap = Gap.pause
  // Whether text that hadn't gone waited as the Mac's caret went elsewhere: it presses no key where that is now.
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

  /// Whether something waits for iOS to go on with the keyboard's `text`: a fix of what the Mac has that is no longer
  /// in it, or a phrase that goes whole.
  func owes(_ text: String) -> Bool {
    whole
      ? String(text.dropFirst(start(in: text))) != refused
      : !onMac.isEmpty && !text.hasPrefix(kept + onMac)
  }

  /// iOS typed `words` at the end, or the person a key by hand. A line break or tab among them is pressed, as iOS types
  /// final words so and never a changed guess.
  ///
  /// - Parameters:
  ///   - words: What was typed.
  ///   - text: The keyboard's text before it.
  /// - Returns: What goes to the Mac.
  mutating func type(_ words: String, after text: String) -> [TypingBuffer.Sent] {
    let now = text + words
    // After text of which nothing is left to go all that is typed goes, whatever it is, unless iOS gives words again.
    if !tookBack, onMac.isEmpty, start(in: text) == text.count {
      keep(now.prefix(begins(at: text.count, in: Array(now), after: known(in: text))))
      gap = .pause
    }
    // iOS may type a space by itself before the final words.
    let final = tookBack && words != " "
    tookBack = tookBack && !final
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
    let start = start(in: text)
    let rest = text.dropFirst(start)
    // A guess taken back says nothing of what is kept, which the final words are still to be told from.
    if !rest.isEmpty {
      keep(text.prefix(start))
    }
    let same = zip(onMac, rest)
      .prefix { $0 == $1 }
      .count
    let deletes = MacDelete.count(onMac.dropFirst(same))
    let added = rest.dropFirst(same)
      .prefix { TextSending.problem(String($0)) == nil }
    onMac = String(rest.prefix(same) + added)
    refused = String(rest.dropFirst(onMac.count))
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
      gap = .pause
      sent += [.typed(key)] + settle(text)
    }
    return sent
  }

  /// Something came between what was said and what is said next: nothing that went changes any more. Until something
  /// is said, what parts the two most says how that begins.
  ///
  /// - Parameters:
  ///   - gap: What came.
  ///   - text: The keyboard's text where all of it was said before, what of it hadn't gone too; nil where that still
  ///     goes.
  mutating func keep(_ gap: Gap, all text: String? = nil) {
    freeze()
    self.gap = max(self.gap, gap)
    stays = stays || gap == .move && !refused.isEmpty
    if let text, refused.isEmpty, !tookBack {
      kept = text
    } else if text == nil, gap == .key, kept.last == " " {
      // The key may have taken that space, or typed after it.
      kept.removeLast()
    }
  }

  /// A Delete by hand took the last character of the keyboard's text: what is left was all said before, and is known to
  /// be there where it is what the Mac has left too.
  ///
  /// - Parameter text: The keyboard's text after it.
  mutating func erase(to text: String) {
    let left = moved ? nil : MacDelete.left(of: tail, after: 1)
    keep(.key, all: text)
    moved = kept != left
  }

  // iOS's own text of what was said before is kept from here on, which the Mac may have in other words.
  private mutating func keep(_ said: Substring) {
    moved = moved || kept != said
    kept = String(said)
  }

  // Nothing that went changes any more.
  private mutating func freeze() {
    gap = onMac.isEmpty ? gap : .pause
    kept += onMac
    onMac = ""
    moved = true
  }

  // Where what is said next begins in `text`: after what is kept, and but for a pause, at the next new word, or line
  // break, after that.
  private func start(in text: String) -> Int {
    guard gap != .pause || !text.hasPrefix(kept) else {
      return kept.count
    }
    let now = Array(text)
    let known = known(in: text)
    guard gap != .pause else {
      return known
    }
    let first = now[known...].firstIndex { CommittedText.key($0) != nil || !$0.isWhitespace && !$0.isPunctuation }
    return first.map { begins(at: $0, in: now, after: known) } ?? now.count
  }

  // Where what is said at `place` begins to go, all up to `known` said before it: after a key by hand with the space
  // before it, at another place with none, and after a pause where it is.
  private func begins(at place: Int, in text: [Character], after known: Int) -> Int {
    guard gap != .pause else {
      return place
    }
    let first = text[place...].firstIndex { $0 != " " } ?? text.count
    let space = text[max(known - 1, 0)..<first].lastIndex(where: \.isWhitespace)
    return space.map { gap == .move ? $0 + 1 : max($0, known) } ?? first
  }

  // How much of `text` says what is kept, however iOS changed it since: up to the word where the two differ least, and
  // the last of several, so nothing that went goes again; but never less than they begin alike with, or than the line
  // breaks that were pressed.
  private func known(in text: String) -> Int {
    let alike = zip(kept, text)
      .prefix { $0 == $1 }
      .count
    let pressed = text.enumerated()
      .filter { CommittedText.key($1) != nil }
      .prefix(kept.count { CommittedText.key($0) != nil })
      .last
    let known = max(alike, pressed.map { $0.offset + 1 } ?? 0, said(in: text))
    let spaces = text.dropFirst(known)
      .prefix { $0 == " " }
    return kept.last == " " ? known + spaces.count : known
  }

  // Where the word of `text` ends up to which it differs least from what is kept. A word put in counts 1, one left out
  // 2, one changed 2, or 1 where it begins alike, and a full stop or its like 3, which iOS drops and never makes a word
  // of: of 6,000 sentences changed at random 26 had a word typed twice so, and 276 with each letter compared by itself.
  private func said(in text: String) -> Int {
    let went = Self.words(in: kept)
      .map { $0.lowercased() }
    let words = Self.words(in: text)
    let now = words.map { $0.lowercased() }
    let same = zip(went, now)
      .prefix { $0 == $1 }
      .count
    // How much each start of what follows differs from as much of what is kept as was gone through.
    var differs = Array(0...now.count - same)
    for word in went[same...] {
      var corner = differs[0]
      differs[0] += 2
      for (index, other) in now[same...].enumerated() {
        let changed = corner + Self.change(of: word, to: other)
        corner = differs[index + 1]
        differs[index + 1] = min(changed, differs[index] + 1, corner + 2)
      }
    }
    let least = differs.min()
    let last = words.prefix(same + (differs.lastIndex { $0 == least } ?? 0)).last
    return last.map { text.distance(from: text.startIndex, to: $0.endIndex) } ?? 0
  }

  private static func change(of word: String, to other: String) -> Int {
    guard word != other else {
      return 0
    }
    return word.first == other.first ? 1 : endsPart(word) && !endsPart(other) ? markMadeWord : 2
  }

  // As much as the mark left out and the word put in, so the mark counts as dropped and the word as new.
  private static let markMadeWord = 3

  // Whether it is a mark that ends a sentence or a part of one, in any script.
  private static func endsPart(_ word: String) -> Bool {
    word.unicodeScalars.allSatisfy(\.properties.isTerminalPunctuation)
  }

  // The words of `text`, in any script, and what else is in it but spaces, each character by itself.
  private static func words(in text: String) -> [Substring] {
    var words: [Substring] = []
    var rest = text[...]
    text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, word, _, _ in
      words += marks(in: rest[..<word.lowerBound]) + [text[word]]
      rest = text[word.upperBound...]
    }
    return words + marks(in: rest)
  }

  private static func marks(in text: Substring) -> [Substring] {
    text.indices.filter { !text[$0].isWhitespace }
      .map { text[$0...$0] }
  }
}
