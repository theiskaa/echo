import EchoWire

/// When the on-screen keyboard follows the Mac's focus, as on the iPad's own fields: it comes a moment after focus is
/// newly placed in a field, and goes a moment after focus leaves a field, or an app that won't say, for what takes no
/// typing, unless text waits in the strip. The first focus heard only says where things stand. A focus the app won't
/// say anything of neither brings it nor takes it away, and a hide of the person's own holds until focus is newly
/// placed. Each change waits on the newest focus, so passing through other elements brings nothing. Pure.
nonisolated struct FieldKeyboard {
  /// What the keyboard does once the focus has settled.
  enum Change: Equatable {
    case show
    case hide
  }

  /// How long focus stays in a field before the keyboard comes, so a click from one field to the next, or a web page
  /// focusing its body before its input, brings it once. A starting value, not measured.
  static let showAfter = Duration.milliseconds(150)
  /// How long focus stays off a field before the keyboard goes, so Return in a chat field that moves focus away and
  /// back keeps it. A starting value, not measured.
  static let hideAfter = Duration.milliseconds(400)

  /// Whether the keyboard up now came by focus, not by the person, so a hardware keyboard takes only it away.
  private var brought = false
  // The turn and field last heard; nil before the first.
  private var last: (turn: UInt8, field: Focus.Field)?
  // What waits for the focus to settle, and when it is due.
  private var waiting: (change: Change, due: Duration)?

  /// A focus came from the Mac at `now`.
  ///
  /// - Parameters:
  ///   - focus: Whether what has focus takes typing, and its turn.
  ///   - now: When it came, on the clock ``due(at:up:busy:)`` is asked by.
  /// - Returns: How long until a change is due, if one waits now.
  mutating func heard(_ focus: Focus, at now: Duration) -> Duration? {
    defer { last = (focus.turn, focus.field) }
    guard let last, focus.turn != last.turn else {
      return nil
    }
    switch focus.field {
    case .text, .secret:
      waiting = (.show, now + Self.showAfter)
    case .notText where last.field != .notText:
      waiting = (.hide, now + Self.hideAfter)
    case .notText:
      break
    case .unknown:
      waiting = nil
    }
    return waiting.map { $0.due - now }
  }

  /// The change due by `now`, once.
  ///
  /// - Parameters:
  ///   - now: The time on the clock ``heard(_:at:)`` was told by.
  ///   - up: Whether the keyboard is up.
  ///   - busy: Whether text waits in the strip, an input method composes or the person dictates, which keep it up.
  /// - Returns: The change; nil while none is due, or when it would change nothing.
  mutating func due(at now: Duration, up: Bool, busy: Bool) -> Change? {
    guard let waiting, now >= waiting.due else {
      return nil
    }
    self.waiting = nil
    switch waiting.change {
    case .show:
      brought = brought || !up
      return waiting.change
    case .hide:
      guard up, !busy else {
        return nil
      }
      brought = false
      return .hide
    }
  }

  /// The person brought the keyboard, or hid it: a keyboard waiting to come doesn't, and whichever is up is theirs.
  mutating func personChose() {
    brought = false
    if waiting?.change == .show {
      waiting = nil
    }
  }

  /// A hardware keyboard was attached, which the person will type on.
  ///
  /// - Returns: Whether the keyboard goes: only one focus brought does.
  mutating func hardwareKeyboardAttached() -> Bool {
    defer { brought = false }
    return brought
  }

  /// A new session began: its first focus only says where things stand.
  mutating func startOver() {
    last = nil
    waiting = nil
  }
}
