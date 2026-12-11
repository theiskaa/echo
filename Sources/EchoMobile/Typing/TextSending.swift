import EchoFront
import EchoUI
import EchoWire

/// Committed text as it goes to the Mac: a line break as Return between two texts, a carriage return with or without a
/// line feed as one Return, a tab as Tab, other controls dropped, as text can't carry them, and text longer than one
/// message carries in several, cut between characters; and the one character that never goes, as with the modifiers
/// down it would lock the Mac or log out of it. Pure.
nonisolated enum TextSending {
  /// One part of the text.
  enum Part: Equatable {
    /// Text, as one message.
    case text(TypedText)
    /// A key pressed, Return or Tab.
    case key(UInt16)
  }

  /// What a chord does that cuts the person off from the Mac.
  enum CutOff: Equatable, Sendable {
    /// ⌃⌘Q: the Mac's screen locks, and Echo can't unlock it from here.
    case locks
    /// ⇧⌘Q or ⌥⇧⌘Q: the Mac logs out, which ends Echo there.
    case logsOut
  }

  // The chords that lock the Mac or log out of it, with Q.
  private static let cutOffs: [(modifiers: Modifiers, cut: CutOff)] = [
    ([.control, .command], .locks), ([.shift, .command], .logsOut), ([.option, .shift, .command], .logsOut),
  ]

  /// What one character typed with `held` would do if it cut the person off: the shared Mac types one character with
  /// a modifier held as the key that types it there, with ⇧ for a capital, and "q" in either case, or any character
  /// outside ASCII, which a layout without Latin letters can put on the Q key, may be Q.
  ///
  /// - Parameters:
  ///   - text: The text typed.
  ///   - held: The modifiers down on the Mac: the row's latches and a hardware keyboard's.
  /// - Returns: What it would do; nil for a chord that cuts nothing off, or text that goes as text.
  static func cutsOff(typing text: String, with held: Modifiers) -> CutOff? {
    guard text.count == 1, let character = text.first else {
      return nil
    }
    let chords: [Modifiers]
    switch character {
    case "q": chords = [held]
    case "Q": chords = [held.union(.shift)]
    case _ where !character.isASCII: chords = [held, held.union(.shift)]
    default: return nil
    }
    return chords.lazy
      .compactMap { chord in cutOffs.first { $0.modifiers == chord.intersection(.chord) }?.cut }
      .first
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

  /// Text that goes with nothing held on the Mac, a fix of what was sent or longer text, as the messages that type it:
  /// the modifiers held there come up first, each with those left after it, then each Delete and each part with none,
  /// then the modifiers go down again as they were. So no piece of it becomes a shortcut, and each Delete deletes one
  /// character.
  ///
  /// - Parameters:
  ///   - deletes: How many Deletes go first.
  ///   - text: The text after them.
  ///   - held: The modifiers the Mac holds.
  /// - Returns: The messages, in order.
  static func plainly(deletes: Int, _ text: String, holding held: Modifiers) -> [InputMessage] {
    let modifiers = RowShortcutRules.modifiers.filter { held.contains($0.modifier) }
    var left = held
    var ups: [InputMessage] = []
    for modifier in modifiers {
      left.remove(modifier.modifier)
      ups += press(modifier.key, down: false, left)
    }
    let none = left
    var downs: [InputMessage] = []
    for modifier in modifiers {
      left.insert(modifier.modifier)
      downs += press(modifier.key, down: true, left)
    }
    let typed = (Array(repeating: Part.key(KeyCode.delete), count: deletes) + parts(text))
      .flatMap { part -> [InputMessage] in
        switch part {
        case .key(let code):
          [true, false].compactMap { Key(code: code, down: $0, modifiers: none) }
            .map(InputMessage.key)
        case .text(let piece):
          [.text(piece)]
        }
      }
    return ups + typed + downs
  }

  /// The key a character is pressed as, if it is one: Return or Tab.
  static func key(_ character: Character) -> UInt16? {
    switch character {
    case "\n", "\r", "\r\n": KeyCode.returnKey
    case "\t": KeyCode.tab
    default: nil
    }
  }

  // A modifier of the keys row going down or up, with the modifiers down after it.
  private static func press(_ key: KeyRowKey, down: Bool, _ modifiers: Modifiers) -> [InputMessage] {
    guard let code = KeyRowPresses.code(key), let press = Key(code: code, down: down, modifiers: modifiers) else {
      return []
    }
    return [.key(press)]
  }
}
