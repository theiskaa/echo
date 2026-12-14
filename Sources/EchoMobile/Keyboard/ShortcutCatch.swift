import EchoFront
import EchoWire

/// The control shortcut among the keys a view takes, caught before anything goes to the Mac: its press takes control
/// or gives it back, once however long it is held, and its key's up is swallowed, so nothing else sees half of it, even
/// once its modifiers are let go first. Every other key comes up as it went down: a key's up that looks like the
/// shortcut only because its modifiers went down after it is that key's own. The up of a press never seen here is
/// swallowed when it is the shortcut, as when the menu's Take Control took the press. Each press is told by the keys it
/// came from, a hardware keyboard or the keys row: a key already down on the Mac from one is never the shortcut from
/// the other, so neither press loses its up to it. Pure.
nonisolated struct ShortcutCatch: Equatable {
  /// What a key does.
  enum Outcome: Equatable {
    /// The shortcut went down: control is taken or given back.
    case toggle
    /// Part of the shortcut, which goes nowhere.
    case swallow
    /// Any other key, which goes on as it would.
    case other
  }

  /// The keys a press comes from.
  enum Source: Equatable, Hashable {
    /// A hardware keyboard, and the menu's keys.
    case keyboard
    /// The keys row.
    case row
  }

  // A key of one source.
  private struct Press: Equatable, Hashable {
    let source: Source
    let code: UInt16
  }

  // The shortcut's key, from its press caught here to its up, and whether the menu's item caught it, whose up may never
  // come here.
  private var held: Press?
  private var byMenu = false
  // The keys whose press was seen here and not caught, which come up as they went down.
  private var seen: Set<Press> = []

  /// A key went down.
  ///
  /// - Parameters:
  ///   - code: Its code.
  ///   - source: The keys it came from.
  ///   - modifiers: The modifiers it goes with.
  ///   - shortcut: The control shortcut.
  /// - Returns: What it does.
  mutating func down(
    _ code: UInt16,
    from source: Source = .keyboard,
    modifiers: Modifiers,
    shortcut: ControlShortcut
  ) -> Outcome {
    let press = Press(source: source, code: code)
    let downElsewhere = seen.union([held].compactMap(\.self))
      .contains { $0.code == code && $0.source != source }
    guard shortcut.matches(code, modifiers), !downElsewhere else {
      // A fresh press of the shortcut's key alone is that key's own.
      if held == press {
        held = nil
      }
      seen.insert(press)
      return .other
    }
    seen.remove(press)
    held = press
    byMenu = false
    return .toggle
  }

  /// A key came up.
  ///
  /// - Parameters:
  ///   - code: Its code.
  ///   - source: The keys it came from.
  ///   - modifiers: The modifiers it goes with.
  ///   - shortcut: The control shortcut.
  /// - Returns: What it does.
  mutating func up(
    _ code: UInt16,
    from source: Source = .keyboard,
    modifiers: Modifiers,
    shortcut: ControlShortcut
  ) -> Outcome {
    let press = Press(source: source, code: code)
    if held == press {
      held = nil
      return .swallow
    }
    if seen.remove(press) != nil {
      return .other
    }
    return shortcut.matches(code, modifiers) ? .swallow : .other
  }

  /// The menu's Take Control was chosen: whether it takes or gives back control. Chosen by the shortcut's own keys, its
  /// modifiers held, it does so once until the key comes up, however often the menu's key repeats; chosen with the
  /// pointer, every time.
  ///
  /// - Parameters:
  ///   - held: The modifiers of the modifier keys held.
  ///   - shortcut: The control shortcut.
  /// - Returns: Whether it toggles.
  mutating func menu(held: Modifiers, shortcut: ControlShortcut) -> Bool {
    let chord = shortcut.modifiers.intersection(.chord)
    guard !chord.isEmpty, held.isSuperset(of: chord) else {
      return true
    }
    let press = Press(source: .keyboard, code: shortcut.keyCode)
    guard self.held != press else {
      return false
    }
    self.held = press
    byMenu = true
    return true
  }

  /// A modifier key went down or came up: once the shortcut's modifiers are no longer all held, a press the menu's item
  /// caught is over, as its key's up may never come here, so the next press of the shortcut toggles again.
  ///
  /// - Parameters:
  ///   - held: The modifiers of the modifier keys held.
  ///   - shortcut: The control shortcut.
  mutating func modifiersHeld(_ held: Modifiers, shortcut: ControlShortcut) {
    guard byMenu, !held.isSuperset(of: shortcut.modifiers.intersection(.chord)) else {
      return
    }
    self.held = nil
    byMenu = false
  }

  /// Control began or stopped: no key seen before goes on as it went down, as none of them is down on the Mac, and the
  /// keys row starts afresh, its presses forgotten. A hardware keyboard's press of the shortcut stays caught until its
  /// up, so the press that took or gave back control never toggles again, however often the menu's key repeats.
  mutating func controlChanged() {
    seen = []
    if held?.source == .row {
      held = nil
    }
  }

  /// No key's up comes here any more, as the view stopped taking the keys.
  mutating func forget() {
    held = nil
    byMenu = false
    seen = []
  }

  /// No key's up comes here any more from `source`, as a hardware keyboard went: the other's presses come up as ever.
  ///
  /// - Parameter source: The keys that went.
  mutating func forget(_ source: Source) {
    if held?.source == source {
      held = nil
      byMenu = false
    }
    seen = seen.filter { $0.source != source }
  }
}
