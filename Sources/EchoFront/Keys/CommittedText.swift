import EchoLink
import EchoWire

/// Committed text as it goes to the Mac: a line break as Return between two texts, a carriage return with or without a
/// line feed as one Return, a tab as Tab, other controls dropped, as text can't carry them, and text longer than one
/// message carries in several, cut between characters; and the one character that never goes, as with the modifiers
/// down it would lock the Mac or log out of it (``CutOff``). Pure.
package enum CommittedText {
  /// One part of the text.
  package enum Part: Equatable {
    /// Text, as one message.
    case text(TypedText)
    /// A key pressed, Return or Tab.
    case key(UInt16)
  }

  /// The parts, in order.
  ///
  /// - Parameter text: Committed text.
  /// - Returns: Its parts.
  package static func parts(_ text: String) -> [Part] {
    var parts: [Part] = []
    var run = ""
    var bytes = 0
    func flush() {
      if let typed = TypedText(run) {
        parts.append(.text(typed))
      }
      run = ""
      bytes = 0
    }
    for character in text {
      if let key = key(character) {
        flush()
        parts.append(.key(key))
        continue
      }
      guard TypedText(String(character)) != nil else {
        continue
      }
      let size = character.utf8.count
      if bytes + size > TypedText.longest {
        flush()
      }
      run.append(character)
      bytes += size
    }
    flush()
    return parts
  }

  /// The key a character is pressed as, if it is one: Return or Tab.
  package static func key(_ character: Character) -> UInt16? {
    switch character {
    case "\n", "\r", "\r\n": KeyCode.returnKey
    case "\t": KeyCode.tab
    default: nil
    }
  }

  /// What one character typed with `held` would do if it cut the person off: the shared Mac types one character with
  /// a modifier held as the key that types it there, with ⇧ for a capital, so "q" in either case is Q on any layout. A
  /// character outside ASCII may be Q only on a Mac whose layout has no Latin letters, which only the shared Mac knows,
  /// and it posts nothing for one that is.
  ///
  /// - Parameters:
  ///   - text: The text typed.
  ///   - held: The modifiers down on the Mac: the row's latches and a hardware keyboard's.
  /// - Returns: What it would do; nil for a chord that cuts nothing off, or text that isn't "q".
  package static func cutsOff(typing text: String, with held: Modifiers) -> CutOff? {
    let chord: Modifiers
    switch text {
    case "q": chord = held
    case "Q": chord = held.union(.shift)
    default: return nil
    }
    return CutOff.withQ(chord)
  }
}
