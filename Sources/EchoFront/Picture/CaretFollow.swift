import EchoWire

/// When the view follows the caret: for ``typingWindow`` after the person types, pastes, presses a shortcut or brings
/// Echo's keyboard up, so a caret moving by itself moves nothing. A caret the app moves in the same focus with nothing
/// sent in the last ``echo`` strays, and is not followed until ``calm`` after the last such move: a terminal app
/// showing a list hides its cursor and leaves it wherever its last redraw ended. The person's own hand on the view, a
/// pinch or a pan, pauses it until the next character, Delete, Return or arrow they type; the pointer moving the view
/// pauses it until then or until they bring the keyboard up. A shortcut, as ⌃A, is no typing: its caret is followed,
/// but it ends no pause (``isTyping(_:held:)``). Pure.
package struct CaretFollow: Equatable {
  // What moved the view, which pauses it.
  private enum Pause {
    case hand
    case pointer
  }

  /// How long the caret is followed after a key typed, a paste, a shortcut, a system action, or Echo's keyboard brought
  /// up.
  package static let typingWindow = Duration.seconds(2)
  /// How long after something went to the Mac a caret's move may still be its doing. A starting value, not measured on
  /// a device: Rex tells a caret at most every 100 ms, the shared Mac looks 100 ms after a key and sends at most one
  /// every 100 ms, and the rest is left for the link.
  package static let echo = Duration.milliseconds(500)
  /// How long after the app last moved the caret by itself it is followed again. Codex 0.179.0, asking a question while
  /// its timer ran, left its hidden cursor standing up to 970 ms between moves, so this is longer than that and
  /// ``echo`` together: one key pressed in the list never hides that the caret strays. A quick run of keys can, as each
  /// one's ``echo`` hides the moves after it.
  package static let calm = Duration.seconds(2)

  private var pause: Pause?
  // When the caret was last to be followed from: a key typed, a paste, a shortcut, a system action, or Echo's keyboard
  // brought up; nil before any.
  private var typed: Duration?
  // When anything that may move the caret last went to the Mac.
  private var acted: Duration?
  // When the app last moved the caret by itself.
  private var strayed: Duration?
  // The caret last told and the turn of its focus.
  private var caret: Region?
  private var turn: UInt8?

  /// Whether the person's hand, or the pointer they moved, paused it.
  package var paused: Bool {
    pause != nil
  }

  /// Creates the rule before anything was typed.
  package init() {}

  /// The person typed a key at `now`: following goes on.
  ///
  /// - Parameter now: When.
  package mutating func typed(at now: Duration) {
    typed = now
    pause = nil
  }

  /// The person brought Echo's keyboard up at `now`: the caret is followed as after a key. The pointer's pause ends, as
  /// they moved it to the field they type into; their hand's holds.
  ///
  /// - Parameter now: When.
  package mutating func keyboardCame(at now: Duration) {
    typed = now
    if pause == .pointer {
      pause = nil
    }
  }

  /// `message` went to the Mac at `now`: typing or a paste goes on following, and a shortcut or a system action, which
  /// may move the caret, is followed but ends no pause.
  ///
  /// - Parameters:
  ///   - message: What went.
  ///   - held: The modifiers down on the Mac as it went.
  ///   - now: When.
  package mutating func sent(_ message: InputMessage, held: Modifiers, at now: Duration) {
    switch message {
    case .frameAck, .pointer:
      return
    case .key(let key) where key.down && key.code == KeyCode.v && key.modifiers == .command:
      typed(at: now)
    case _ where Self.isTyping(message, held: held):
      typed(at: now)
    case .key(let key) where key.down && !KeyCode.isModifier(key.code):
      typed = now
    // Text sent with ⌘ or ⌃ held is a shortcut too, as the keys row's ⌃ and then a letter.
    case .text, .systemAction, .open:
      typed = now
    default:
      break
    }
    acted = now
  }

  /// The Mac told its caret at `now`: one that moved in the same focus with nothing sent just before strayed.
  ///
  /// - Parameters:
  ///   - caret: The caret; nil where the app won't say.
  ///   - turn: The focus's turn, which changes as focus is newly placed.
  ///   - now: When.
  package mutating func heard(_ caret: Region?, turn: UInt8, at now: Duration) {
    let moved = self.caret != nil && caret != nil && caret != self.caret && turn == self.turn
    if moved, acted.map({ now - $0 >= Self.echo }) ?? true {
      strayed = now
    }
    self.caret = caret
    self.turn = turn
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

  /// Whether what went to the Mac may move its focus by itself: a key but for a modifier, a system action, or something
  /// opened by name.
  ///
  /// - Parameter message: What went.
  /// - Returns: Whether it may.
  package static func acts(_ message: InputMessage) -> Bool {
    switch message {
    case .key(let key): key.down && !KeyCode.isModifier(key.code)
    case .text, .systemAction, .open: true
    default: false
    }
  }

  /// The person moved the view by hand: following pauses until they type.
  package mutating func handMoved() {
    pause = .hand
  }

  /// The person chose a window for the view to go to: what they moved before no longer pauses it.
  package mutating func windowChosen() {
    pause = nil
  }

  /// The pointer moved the view: following pauses until the person types or brings the keyboard up.
  package mutating func pointerMoved() {
    pause = pause ?? .pointer
  }

  /// Whether the app moved the caret by itself, and it hasn't stood still long enough since to be where the person
  /// types.
  ///
  /// - Parameter now: When.
  /// - Returns: Whether it did.
  package func strays(at now: Duration) -> Bool {
    strayed.map { now - $0 < Self.calm } == true
  }

  /// Whether the caret may be brought into sight at `now`, as what covers the picture changed: no pause holds and it
  /// doesn't stray, however long ago the person typed.
  ///
  /// - Parameter now: When.
  /// - Returns: Whether it may.
  package func allows(at now: Duration) -> Bool {
    !paused && !strays(at: now)
  }

  /// Whether the caret is followed at `now`.
  ///
  /// - Parameter now: When.
  /// - Returns: Whether it is.
  package func follows(at now: Duration) -> Bool {
    allows(at: now) && typed.map { now - $0 < Self.typingWindow } == true
  }
}
