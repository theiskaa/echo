import EchoFront
import EchoUI
import EchoWire

/// The typing strip's text as it goes to the Mac: what keeps a draft from going as the text it shows, and text that
/// goes with nothing held there (``CommittedText`` cuts it into its parts). Pure.
nonisolated enum TextSending {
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

  /// What keeps a draft from going as the text it shows, the first found; nil for text that goes whole, with no key
  /// pressed partway and nothing lost.
  ///
  /// - Parameter draft: The text the strip would send.
  /// - Returns: The problem, if any.
  static func problem(_ draft: String) -> Problem? {
    for character in draft {
      switch CommittedText.key(character) {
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
          code: keys.first { ModifierSides.modifier($0) == row.modifier } ?? KeyRowCodes.code(row.key),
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
    let typed = (Array(repeating: CommittedText.Part.key(KeyCode.delete), count: deletes) + CommittedText.parts(text))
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

  // A modifier key going down or up, with the modifiers down after it.
  private static func press(_ code: UInt16?, down: Bool, _ modifiers: Modifiers) -> [InputMessage] {
    guard let code, let press = Key(code: code, down: down, modifiers: modifiers) else {
      return []
    }
    return [.key(press)]
  }
}
