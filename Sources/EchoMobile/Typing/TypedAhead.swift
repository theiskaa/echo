import EchoFront

/// What was typed in Live, in order, as it goes to the Mac: text, with the Deletes before it that reach what was there
/// already, and the keyboard's own Return and Tab. A Delete takes back what was typed here before it rather than going
/// itself. Pure.
nonisolated struct TypedAhead: Equatable {
  private enum Step: Equatable {
    // Deletes, then text.
    case text(deletes: Int, String)
    // The keyboard's own Return or Tab.
    case key(Character)
  }

  /// What stands in its text for Deletes alone, which only reach what was on the Mac already.
  static let deletes: Character = "\u{8}"

  private var steps: [Step] = []

  /// What was typed.
  ///
  /// - Parameter sent: What the keyboard's calls send, in order.
  init(_ sent: [TypingBuffer.Sent] = []) {
    add(sent)
  }

  /// Text as dots, as a password field shows it, one for each Delete that takes it, but for its line breaks.
  static func dots(_ text: String) -> String {
    text.map { $0.isNewline ? String($0) : String(repeating: "•", count: MacDelete.count(String($0))) }
      .joined()
  }

  /// What goes to the Mac, in order, a Return or Tab as text too, so no modifier held as it goes joins it.
  var sent: [TypingBuffer.Sent] {
    steps.map { step in
      switch step {
      case .text(let deletes, let text): .fix(deletes: deletes, text: text)
      case .key(let key): .text(String(key))
      }
    }
  }

  /// It as text to read, a Return as a line break, and Deletes alone as one character (``deletes``).
  var text: String {
    let text = steps.map { step in
      switch step {
      case .text(_, let text): text
      case .key(let key): String(key)
      }
    }
    .joined()
    return text.isEmpty && !steps.isEmpty ? String(Self.deletes) : text
  }

  /// More was typed.
  ///
  /// - Parameters:
  ///   - sent: What the keyboard's call sends, in order.
  ///   - hidden: Whether it is only to be shown, its text as dots.
  mutating func add(_ sent: [TypingBuffer.Sent], hidden: Bool = false) {
    for item in sent {
      switch item {
      case .typed(let character) where CommittedText.key(character) != nil:
        steps.append(.key(character))
      case .typed(let character):
        add(deletes: 0, String(character), hidden: hidden)
      case .text(let text):
        add(deletes: 0, text, hidden: hidden)
      case .delete:
        add(deletes: 1, "", hidden: hidden)
      case .fix(let deletes, let text):
        add(deletes: deletes, text, hidden: hidden)
      }
    }
  }

  private mutating func add(deletes: Int, _ text: String, hidden: Bool) {
    let text = hidden ? Self.dots(text) : text
    var step = (deletes: deletes, text: text)
    if case .text(let before, let typed)? = steps.last {
      steps.removeLast()
      step = (before + max(.zero, deletes - MacDelete.count(typed)), MacDelete.left(of: typed, after: deletes) + text)
    }
    if step != (.zero, "") {
      steps.append(.text(deletes: step.deletes, step.text))
    }
  }
}
