import EchoFront
import EchoWire

/// The text the on-screen keyboard reads and writes through the stage's text input, counted in UTF-16 units as UIKit
/// counts them. It is a short tail of what was already sent, which a keyboard reads back to fix (dictation correcting
/// a word, the double-space period, a syllable built by replacing its letter), then what waits here: an input method's
/// marked text, and text held in the strip. Committed text goes at once unless text waits, the buffer holds, or it is
/// several characters with a line break, a tab or a character that can't go inside, which waits to be looked at; a fix
/// that reaches the tail goes as the Deletes that take what it changes there (``MacDelete``), then the new text. What
/// is dictated in Live is changed again and again by iOS, which looks for all it wrote: the tail is never cut
/// meanwhile, and the Mac is made to match it (``DictatedText``). For a password field nothing is kept: no tail, and
/// nothing waits, so what is dictated into it goes nowhere. Pure.
nonisolated struct TypingBuffer: Equatable {
  /// What goes to the Mac, in order.
  enum Sent: Equatable {
    /// One character typed by itself, Return and Tab among them, which the Mac may take with the modifiers held.
    case typed(Character)
    /// Committed text longer than a character, line breaks and tabs among it, which goes with nothing held.
    case text(String)
    /// Delete, pressed by the person.
    case delete
    /// A fix of what was sent: the Deletes that take what it changes there, then the text in its place, with nothing
    /// held.
    case fix(deletes: Int, text: String)

    /// Whether it is a Return, Tab, Space or Delete by itself.
    var isKey: Bool {
      switch self {
      case .typed(let character): character.isWhitespace
      case .delete: true
      case .text, .fix: false
      }
    }

    /// As it goes when it was said rather than typed: one character by itself, "5", is text as any other, never a key
    /// that takes the modifiers held.
    var spoken: Sent {
      if case .typed(let character) = self {
        return .text(String(character))
      }
      return self
    }
  }

  /// The most characters of what was sent kept to read back: about a sentence.
  static let tailLimit = 64

  /// What was sent and may still be read back, with the Mac's caret at its end.
  private(set) var tail = ""
  /// What waits here, after the tail: marked text and text held in the strip.
  private(set) var unsent = ""
  /// The marked text, in units of the whole text; nil while nothing is marked.
  private(set) var marked: Range<Int>?
  /// The selection, in units of the whole text.
  private(set) var selection = 0..<0
  /// Whether committed text waits here instead of going, as while the person writes a line in Line.
  var holds = false
  /// Whether the person dictates now. Each dictation changes only what it typed itself.
  var dictates = false {
    didSet {
      if dictates, !oldValue {
        dictated = nil
      }
    }
  }
  /// Whether what is dictated goes whole, never with a Delete (``DictatedText/whole``).
  var dictatesWhole = false {
    didSet {
      dictated?.whole = dictatesWhole
    }
  }
  /// What the Mac has of what was dictated last, until a key is typed by hand once the dictation is over.
  private(set) var dictated: DictatedText?
  // How much of the tail's end came one character at a time while dictating, since iOS last wrote words there.
  private var keyed = 0
  /// Whether the Mac's field is a password field, of which nothing is kept here. An input method's word being chosen
  /// as it becomes one stays as waiting text, chosen no more, so nothing typed for the password joins it.
  var secret = false {
    didSet {
      if secret {
        marked = nil
        dictated = nil
      }
    }
  }
  /// Whether the text changed by itself in the last call, as the tail was cut or emptied, which the keyboard must be
  /// told of once that call has returned.
  private(set) var changedItself = false

  /// The whole text.
  var text: String {
    tail + unsent
  }

  /// How long it is.
  var length: Int {
    tail.utf16.count + unsent.utf16.count
  }

  /// What waits here that isn't marked: the text the strip can send.
  var waiting: String {
    guard let marked else {
      return unsent
    }
    let units = Array(unsent.utf16)
    let start = marked.lowerBound - tailLength
    let end = marked.upperBound - tailLength
    return String(decoding: Array(units[..<start]) + Array(units[end...]), as: UTF16.self)
  }

  /// Whether something dictated waits for iOS to go on with it (``settleDictated()``): once the dictation is over the
  /// final words for some it took back too, as what is typed after those is the person's.
  var owes: Bool {
    dictated.map { $0.owes(tail) || !dictates && $0.tookBack } ?? false
  }

  // Whether text from the keyboard is dictation's: while the person dictates, and after it as long as a change iOS
  // makes to its words isn't settled.
  private var dictatesOn: Bool {
    dictates || owes
  }

  private var tailLength: Int {
    tail.utf16.count
  }

  /// The text in `range`, clamped to the text.
  func text(in range: Range<Int>) -> String {
    let units = Array(text.utf16)
    let clamped = range.clamped(to: 0..<units.count)
    return String(decoding: units[clamped], as: UTF16.self)
  }

  /// Committed text from the keyboard, in place of the selection here, or of the marked text.
  ///
  /// - Parameters:
  ///   - string: The text.
  ///   - held: The modifiers of the keys row that are on, which a key pressed by hand goes with, even while the person
  ///     dictates.
  /// - Returns: What goes to the Mac.
  mutating func insert(_ string: String, held: Modifiers = []) -> [Sent] {
    changedItself = false
    if let marked {
      return commit(replacing: marked, with: string)
    }
    if secret {
      return typeSecret(string)
    }
    guard keepsHere || waits(string) else {
      return send(string, held: held)
    }
    put(string, replacing: selectionInHeld)
    return []
  }

  /// Delete from the keyboard: the character before the caret here, else one Delete on the Mac. In a password field it
  /// is always the Mac's, as nothing typed there is kept here, and what waits here is left as it is.
  ///
  /// - Returns: What goes to the Mac.
  mutating func deleteBackward() -> [Sent] {
    changedItself = false
    if secret {
      return [.delete]
    }
    let owed = pressOwed()
    if !selection.isEmpty, selection.lowerBound >= tailLength {
      remove(selection)
      return owed
    }
    if selection.lowerBound > tailLength {
      remove(characterBefore(selection.lowerBound))
      return owed
    }
    // The caret at the start of what waits: nothing before it here, and what was sent stays as it is.
    guard unsent.isEmpty else {
      return owed
    }
    deleteTail()
    return owed + [.delete]
  }

  /// The keyboard replaced `range` with `string`. Inside what waits here, it changes here; reaching the tail, it is a
  /// fix of what was sent, exactly what it changes: the Deletes go that take all from the range's start to the tail's
  /// end, then the new text and the rest of the tail after the range, as the Mac's caret is at the tail's end.
  /// While text waits here or it holds, or the new text has a line break, a tab or a character that can't go inside,
  /// the Deletes go and the new text waits, ahead of what waits already. While the keyboard's Delete is held, a
  /// deletion reaching the tail, as one taking a whole word, is one more step of that Delete instead: one Delete for
  /// the call at the tail's end, whatever its range and whatever waits here, as a composition, so the held Delete never
  /// deletes more on the Mac than one a call; the keyboard is told the text changed by itself. An empty range replaced
  /// with nothing changes nothing. Until a key is typed by hand after a dictation, a change goes as the dictation's do.
  ///
  /// - Parameters:
  ///   - range: The range, in units of the whole text.
  ///   - string: The new text.
  ///   - deleting: Whether the keyboard's Delete is held now, its calls a run (``DeleteRun``). A range past the text's
  ///     end is none it deletes: dictation takes back what it wrote before a Delete by hand.
  /// - Returns: What goes to the Mac.
  mutating func replace(_ range: Range<Int>, with string: String, deleting: Bool = false) -> [Sent] {
    changedItself = false
    // A password field keeps no tail to fix, so a replacement is the keyboard typing.
    if secret {
      return typeSecret(string)
    }
    let deleting = deleting && range.upperBound <= length
    let range = range.clamped(to: 0..<length)
    // Nothing replaced with nothing changes nothing.
    if range.isEmpty, string.isEmpty {
      return []
    }
    if deleting, string.isEmpty, range.lowerBound < tailLength {
      let units = Array(text.utf16)
      let wanted = String(
        decoding: Array(units[..<range.lowerBound]) + Array(units[range.upperBound...]),
        as: UTF16.self
      )
      // One Delete at the Mac's caret, the tail's end; what waits here, as a composition, stays as it is.
      let owed = pressOwed()
      deleteTail()
      changedItself = text != wanted
      return owed + [.delete]
    }
    if range.lowerBound >= tailLength {
      if range.isEmpty, range.lowerBound == length, !keepsHere, !waits(string) {
        return send(string)
      }
      if let marked, marked.overlaps(range) || marked.contains(range.lowerBound) {
        self.marked = nil
      }
      put(string, replacing: range)
      return []
    }
    let keeps = keepsHere
    if range.upperBound > tailLength {
      remove(tailLength..<range.upperBound)
    }
    let units = Array(tail.utf16)
    guard !dictates, dictated == nil else {
      let owed = takeOutKeyed(after: range.upperBound)
      let units = Array(tail.utf16)
      let changed = units[..<range.lowerBound] + string.utf16 + units[min(range.upperBound, units.count)...]
      let text = String(decoding: changed, as: UTF16.self)
      return owed + dictate(text) { $0.change(to: text, takesBack: string.isEmpty) }
    }
    let start = characterStart(at: range.lowerBound, in: tail)
    let deletes = MacDelete.count(String(decoding: units[start...], as: UTF16.self))
    // The Deletes take the whole character the range starts inside: what comes before the range there goes again.
    let changed = units[start..<range.lowerBound] + string.utf16 + units[min(range.upperBound, units.count)...]
    let fixed = String(decoding: changed, as: UTF16.self)
    tail = String(decoding: units[..<start], as: UTF16.self)
    shift(by: start - units.count)
    // A fix that would press Return or Tab, or lose a character, waits to be looked at: even a lone line break, which
    // the keyboard put in place of what was sent and the person never typed as Return.
    guard !keeps, TextSending.problem(fixed) == nil else {
      put(fixed, at: tailLength)
      return [.fix(deletes: deletes, text: "")]
    }
    selection = length..<length
    _ = send(fixed)
    return [.fix(deletes: deletes, text: fixed)]
  }

  /// An input method's composition: it replaces the marked text, or goes in at the caret, and stays here, marked, with
  /// its own selection inside it. Empty, it ends with nothing written. In a password field, of which nothing is kept
  /// here, it is dropped, so it never joins a line waiting; what the keyboard commits after it goes as typed.
  ///
  /// - Parameters:
  ///   - string: The composition.
  ///   - selected: The selection inside it.
  mutating func mark(_ string: String, selected: Range<Int>) {
    changedItself = false
    guard !secret else {
      return
    }
    let start: Int
    if let marked {
      start = marked.lowerBound
      put(string, replacing: marked)
    } else {
      start = selectionInHeld.lowerBound
      put(string, replacing: selectionInHeld)
    }
    let count = string.utf16.count
    marked = count > 0 ? start..<(start + count) : nil
    let inside = selected.clamped(to: 0..<count)
    selection = (start + inside.lowerBound)..<(start + inside.upperBound)
  }

  /// The composition is committed as it stands.
  ///
  /// - Returns: What goes to the Mac.
  mutating func unmark() -> [Sent] {
    changedItself = false
    guard let marked else {
      return []
    }
    return commit(replacing: marked, with: text(in: marked))
  }

  /// The keyboard moved the selection: it stays inside what waits here, or at the end while nothing does, as the Mac's
  /// caret can't be moved from here.
  ///
  /// - Parameter range: The selection asked for.
  mutating func select(_ range: Range<Int>) {
    let least = unsent.isEmpty ? length : tailLength
    selection = range.clamped(to: least..<max(least, length))
  }

  /// What was dictated and waits had its time (``DictatedText/wait``): the Mac gets it, and once the dictation is over
  /// all of the tail can be fixed again.
  ///
  /// - Returns: What goes to the Mac.
  mutating func settleDictated() -> [Sent] {
    changedItself = false
    guard dictated != nil, !dictates else {
      return dictated?.settle(tail) ?? []
    }
    let owed = endDictated()
    dictated = DictatedText(after: "", onMac: tail)
    return owed
  }

  /// The tail empties, as what is before the Mac's caret may not be it any more: after a click, a row key, a hardware
  /// key, a let go or a pause. Nothing already sent is deleted from here after it. While the person dictates it stays,
  /// only to be read, as iOS stops the dictation once it no longer finds what it wrote.
  ///
  /// - Parameter gap: What came, as what is dictated next begins after it.
  /// - Returns: Whether the text changed.
  mutating func forgetTail(_ gap: DictatedText.Gap = .key) -> Bool {
    if dictated != nil, dictatesOn {
      dictated?.keep(gap)
      return false
    }
    dictated = nil
    guard !tail.isEmpty else {
      return false
    }
    shift(by: -tailLength)
    tail = ""
    return true
  }

  /// What waits here goes, as Send asks, and the composition stays, marked, after it. It joins the tail, as sent,
  /// unless the buffer holds, as text held never fixes what was sent.
  ///
  /// - Returns: The text to send; empty when nothing waits.
  mutating func take() -> String {
    changedItself = false
    dictated = nil
    let taken = waiting
    let start = marked?.lowerBound ?? length
    selection = marked.map(selection.clamped(to:)) ?? length..<length
    unsent = marked.map(text(in:)) ?? ""
    tail = holds ? "" : tail + taken
    shift(by: tailLength - start)
    trimTail()
    return taken
  }

  /// What waits here goes, as Clear asks, or the visit ends.
  mutating func clear() {
    unsent = ""
    marked = nil
    selection = length..<length
  }

  /// A line kept apart comes back to wait here, where nothing waits.
  ///
  /// - Parameter string: The text.
  mutating func putBack(_ string: String) {
    put(string, at: tailLength)
    selection = length..<length
  }

  // Whether committed text of several characters waits here to be looked at, wherever it would otherwise go: a line
  // break or tab inside it would press Return or Tab partway, and a character that can't go would be lost. One
  // character alone, as the keyboard's own Return, goes as typed. What is dictated never waits here: a line break said
  // there is meant (``DictatedText/type(_:after:)``).
  private func waits(_ string: String) -> Bool {
    !dictatesOn && string.count > 1 && TextSending.problem(string) != nil
  }

  // Whether committed text stays here: while it holds, or while text waits that it would join.
  private var keepsHere: Bool {
    holds || !unsent.isEmpty
  }

  // The selection, kept inside what waits here: what typing replaces.
  private var selectionInHeld: Range<Int> {
    selection.lowerBound >= tailLength ? selection : tailLength..<tailLength
  }

  // Marked text, replaced and committed: it goes when nothing else waits and nothing holds, else it stays.
  private mutating func commit(replacing range: Range<Int>, with string: String) -> [Sent] {
    let others = unsent.utf16.count - range.count
    put(string, replacing: range)
    marked = nil
    let committed = unsent
    guard !holds, others == 0, !waits(committed) else {
      return []
    }
    unsent = ""
    selection = tailLength..<tailLength
    return send(committed)
  }

  // Text typed into a password field, of which nothing is kept here, goes as it is typed, and none dictated does.
  private mutating func typeSecret(_ string: String) -> [Sent] {
    dictates ? [] : send(string)
  }

  // Dictation makes the tail `text`, and `change` says what goes of it.
  private mutating func dictate(_ text: String, _ change: (inout DictatedText) -> [Sent]) -> [Sent] {
    var said = dictated ?? DictatedText(after: tail, whole: dictatesWhole)
    let sent = change(&said)
    dictated = said
    shift(by: text.utf16.count - tailLength)
    tail = text
    return sent
  }

  // A key is pressed by hand: what is owed of the dictated words goes before it. While the person dictates iOS still
  // looks for all it wrote, so the text stays.
  private mutating func pressOwed() -> [Sent] {
    dictates ? dictated?.press(tail) ?? [] : endDictated()
  }

  // Where iOS goes on with its guess before single characters that came after it, those were typed by hand: what is
  // owed goes, they last, and they are no part of the dictated text any more, as a key with a modifier never is.
  private mutating func takeOutKeyed(after end: Int) -> [Sent] {
    let typed = text(in: end..<max(end, tailLength))
    guard dictates, !typed.isEmpty, typed.utf16.count <= keyed else {
      keyed = min(keyed, typed.utf16.count)
      return []
    }
    let owed = pressOwed()
    if dictated?.refused.isEmpty == true {
      let said = text(in: 0..<end)
      shift(by: end - tailLength)
      tail = said
      keyed = 0
      dictated?.keep(typed.last?.isWhitespace == true ? .move : .key, all: said)
      changedItself = true
    }
    return owed
  }

  // The dictation is over: what is owed goes, the tail is what is known to be there before the Mac's caret, and what
  // can't go waits here.
  private mutating func endDictated() -> [Sent] {
    guard var said = dictated else {
      return []
    }
    let owed = said.press(tail)
    dictated = nil
    changedItself = tail != said.tail
    shift(by: said.tail.utf16.count - tailLength)
    tail = said.tail
    if !said.refused.isEmpty {
      put(said.refused, at: tailLength)
    }
    return owed
  }

  // Whether text that comes while the person dictates is a key they press with a modifier of the row on, rather than
  // words of iOS's: one character, but neither a space, which iOS types by itself, nor a final word for what it took
  // back.
  private func isPressed(_ string: String, held: Modifiers) -> Bool {
    !held.isEmpty && string.count == 1 && string != " " && dictated?.tookBack != true
  }

  // Committed text goes, and joins the tail: what follows a line break or tab alone, as the Mac's line or field is a
  // new one, and the last characters only. While the person dictates iOS still looks for all it wrote, which a key
  // pressed by hand isn't part of.
  private mutating func send(_ string: String, held: Modifiers = []) -> [Sent] {
    guard !string.isEmpty else {
      return []
    }
    if !secret, dictatesOn, !isPressed(string, held: held) {
      let before = tail
      keyed = string.count == 1 ? keyed + string.utf16.count : 0
      return dictate(before + string) { $0.type(string, after: before) }
    }
    if !secret, dictates, dictated != nil, let key = string.first {
      let owed = pressOwed()
      dictated?.keep(CommittedText.key(key) == nil ? .key : .move)
      changedItself = true
      return owed + [.typed(key)]
    }
    let owed = endDictated()
    if secret {
      tail = ""
    } else if let last = string.lastIndex(where: { CommittedText.key($0) != nil }) {
      changedItself = true
      tail = String(string[string.index(after: last)...])
    } else {
      tail += string
    }
    trimTail()
    selection = length..<length
    guard string.count == 1, let character = string.first else {
      return owed + [.text(string)]
    }
    return owed + [.typed(character)]
  }

  private mutating func trimTail() {
    let over = tail.count - Self.tailLimit
    if over > 0 {
      shift(by: -tail.prefix(over).utf16.count)
      tail.removeFirst(over)
      changedItself = true
    }
  }

  // Puts text into what waits here, at a place in the whole text.
  private mutating func put(_ string: String, at place: Int) {
    put(string, replacing: place..<place)
  }

  private mutating func put(_ string: String, replacing range: Range<Int>) {
    var units = Array(unsent.utf16)
    let local = (range.lowerBound - tailLength)..<(range.upperBound - tailLength)
    units.replaceSubrange(local.clamped(to: 0..<units.count), with: Array(string.utf16))
    unsent = String(decoding: units, as: UTF16.self)
    let grown = string.utf16.count - range.count
    if let marked, marked.lowerBound >= range.upperBound {
      self.marked = (marked.lowerBound + grown)..<(marked.upperBound + grown)
    }
    let caret = range.lowerBound + string.utf16.count
    selection = caret..<caret
  }

  // Takes `range` out of what waits here; the marked text keeps what is left of it.
  private mutating func remove(_ range: Range<Int>) {
    let kept = marked.map { marked in
      let overlap = marked.clamped(to: range)
      let before = max(0, min(range.upperBound, marked.lowerBound) - range.lowerBound)
      let start = marked.lowerBound - before
      return start..<(start + marked.count - overlap.count)
    }
    put("", replacing: range)
    marked = kept.flatMap { $0.isEmpty ? nil : $0 }
  }

  // The tail changed at its end: what follows it moves by `units`.
  private mutating func shift(by units: Int) {
    if let marked {
      self.marked = (marked.lowerBound + units)..<(marked.upperBound + units)
    }
    selection = max(0, selection.lowerBound + units)..<max(0, selection.upperBound + units)
  }

  // One Delete went to the Mac.
  private mutating func deleteTail() {
    let left = MacDelete.left(of: tail, after: 1)
    keyed = max(0, keyed + left.utf16.count - tailLength)
    shift(by: left.utf16.count - tailLength)
    tail = left
    settle()
    dictated?.erase(to: tail)
  }

  private mutating func settle() {
    selection = selection.clamped(to: 0..<length)
    if unsent.isEmpty {
      selection = length..<length
    }
  }

  // The whole character before `place`, in units of the whole text.
  private func characterBefore(_ place: Int) -> Range<Int> {
    let start = max(tailLength, characterStart(at: place - 1, in: text))
    return start..<place
  }

  // Where the character holding the unit at `place` starts, in units.
  private func characterStart(at place: Int, in string: String) -> Int {
    var start = 0
    for character in string {
      let next = start + character.utf16.count
      if next > place {
        return start
      }
      start = next
    }
    return start
  }
}
