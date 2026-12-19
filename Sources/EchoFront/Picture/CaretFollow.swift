import EchoWire

/// When the view follows the caret: only while the person types, Echo's keyboard up or a key typed in the last
/// ``typingWindow``, so a caret moving by itself moves nothing; and the person's own hand on the view, a pinch, a pan
/// or a glide, pauses it until the next character, Delete, Return or arrow they type. A shortcut, as ⌘C, is no typing:
/// it neither goes on following nor ends the pause (``isTyping(_:held:)``). Pure.
package struct CaretFollow: Equatable {
  /// How long after a key typed the caret is followed without Echo's keyboard up, as with a hardware keyboard.
  package static let typingWindow = Duration.seconds(2)

  /// Whether the person's hand paused it.
  package private(set) var paused = false
  /// When the person last typed; nil before any.
  package private(set) var typed: Duration?

  /// Creates the rule before anything was typed.
  package init() {}

  /// The person typed a key at `now`: following goes on.
  ///
  /// - Parameter now: When.
  package mutating func typed(at now: Duration) {
    typed = now
    paused = false
  }

  // The keys that move through text or edit it, which are typing whatever modifiers go with them, as ⌘← or ⌥⌫; not
  // Tab, whose ⌘Tab switches apps.
  private static let textKeys: Set<UInt16> = [
    KeyCode.left, KeyCode.right, KeyCode.up, KeyCode.down, KeyCode.delete, KeyCode.forwardDelete, KeyCode.returnKey,
    KeyCode.home, KeyCode.end, KeyCode.pageUp, KeyCode.pageDown,
  ]

  /// Whether what went to the Mac is the person typing: a character, or a key that moves through text or edits it, but
  /// never a character or other key with ⌘ or ⌃ down, which the Mac takes as a shortcut, as ⌘C or ⌘V.
  ///
  /// - Parameters:
  ///   - message: What went.
  ///   - held: The modifiers down on the Mac as it went.
  /// - Returns: Whether it is typing.
  package static func isTyping(_ message: InputMessage, held: Modifiers) -> Bool {
    switch message {
    case .key(let key):
      guard key.down, !KeyCode.isModifier(key.code) else {
        return false
      }
      return textKeys.contains(key.code) || key.modifiers.isDisjoint(with: [.command, .control])
    case .text:
      return held.isDisjoint(with: [.command, .control])
    default:
      return false
    }
  }

  /// The person moved the view by hand: following pauses until they type.
  package mutating func handMoved() {
    paused = true
  }

  /// Whether the caret is followed at `now`.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - keyboardUp: Whether Echo's keyboard is up.
  /// - Returns: Whether it is.
  package func follows(at now: Duration, keyboardUp: Bool) -> Bool {
    guard !paused else {
      return false
    }
    return keyboardUp || typed.map { now - $0 < Self.typingWindow } ?? false
  }
}
