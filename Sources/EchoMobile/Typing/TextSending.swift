import EchoFront
import EchoWire

/// Committed text as it goes to the Mac: a line break as Return between two texts, a carriage return with or without a
/// line feed as one Return, a tab as Tab, other controls dropped, as text can't carry them, and text longer than one
/// message carries in several, cut between characters. Pure.
nonisolated enum TextSending {
  /// One part of the text.
  enum Part: Equatable {
    /// Text, as one message.
    case text(TypedText)
    /// A key pressed, Return or Tab.
    case key(UInt16)
  }

  /// The parts, in order.
  ///
  /// - Parameter text: Committed text.
  /// - Returns: Its parts.
  static func parts(_ text: String) -> [Part] {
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

  // The key a character is pressed as, if it is one.
  private static func key(_ character: Character) -> UInt16? {
    switch character {
    case "\n", "\r", "\r\n": KeyCode.returnKey
    case "\t": KeyCode.tab
    default: nil
    }
  }
}
