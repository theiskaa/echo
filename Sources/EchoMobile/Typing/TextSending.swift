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

  /// What keeps a draft from going as text alone: a key it would press that the person didn't choose, or a character
  /// that would be lost on the way.
  enum Problem: Equatable {
    /// A line break, which would press Return partway.
    case lineBreak
    /// A tab, which would press Tab partway, moving to another field.
    case tab
    /// A picture inside the text, which no text carries.
    case picture
    /// Another character that can't go as text.
    case unsendable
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
  /// a modifier held as the key that types it there, with ⇧ for a capital, so "q" in either case is Q on any layout. A
  /// character outside ASCII may be Q only on a Mac whose layout has no Latin letters, which only the shared Mac knows,
  /// and it posts nothing for one that is.
  ///
  /// - Parameters:
  ///   - text: The text typed.
  ///   - held: The modifiers down on the Mac: the row's latches and a hardware keyboard's.
  /// - Returns: What it would do; nil for a chord that cuts nothing off, or text that isn't "q".
  static func cutsOff(typing text: String, with held: Modifiers) -> CutOff? {
    let chord: Modifiers
    switch text {
    case "q": chord = held
    case "Q": chord = held.union(.shift)
    default: return nil
    }
    return cutOffs.first { $0.modifiers == chord.intersection(.chord) }?.cut
  }

  /// What keeps a draft from going as the text it shows, the first found; nil for text that goes whole, with no key
  /// pressed partway and nothing lost.
  ///
  /// - Parameter draft: The text the strip would send.
  /// - Returns: The problem, if any.
  static func problem(_ draft: String) -> Problem? {
    for character in draft {
      switch key(character) {
      case KeyCode.returnKey: return .lineBreak
      case KeyCode.tab: return .tab
      default: break
      }
      if character == objectReplacement {
        return .picture
      }
      if TypedText(String(character)) == nil {
        return .unsendable
      }
    }
    return nil
  }

  // What text holds in place of a picture or another object inside it.
  private static let objectReplacement: Character = "\u{FFFC}"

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
  /// character. A modifier held on a keyboard comes up and goes down by its own key, so the Mac holds the side it held.
  ///
  /// - Parameters:
  ///   - deletes: How many Deletes go first.
  ///   - text: The text after them.
  ///   - held: The modifiers the Mac holds.
  ///   - keys: The modifier keys held on a keyboard, by their codes.
  /// - Returns: The messages, in order.
  static func plainly(deletes: Int, _ text: String, holding held: Modifiers, keys: [UInt16]) -> [InputMessage] {
    let modifiers = RowShortcutRules.modifiers.filter { held.contains($0.modifier) }
      .map { row in
        (
          code: keys.first { ModifierSides.modifier($0) == row.modifier } ?? KeyRowPresses.code(row.key),
          modifier: row.modifier
        )
      }
    var left = held
    var ups: [InputMessage] = []
    for key in modifiers {
      left.remove(key.modifier)
      ups += press(key.code, down: false, left)
    }
    let none = left
    var downs: [InputMessage] = []
    for key in modifiers {
      left.insert(key.modifier)
      downs += press(key.code, down: true, left)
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

  // A modifier key going down or up, with the modifiers down after it.
  private static func press(_ code: UInt16?, down: Bool, _ modifiers: Modifiers) -> [InputMessage] {
    guard let code, let press = Key(code: code, down: down, modifiers: modifiers) else {
      return []
    }
    return [.key(press)]
  }
}
