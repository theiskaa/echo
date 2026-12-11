import EchoFront
import EchoWire

/// The control shortcut among the keys a view takes, caught before anything goes to the Mac: its press takes control
/// or gives it back, once however long it is held, and its key's up is swallowed, so nothing else sees half of it, even
/// once its modifiers are let go first. Every other key comes up as it went down: a key's up that looks like the
/// shortcut only because its modifiers went down after it is that key's own. The up of a press never seen here is
/// swallowed when it is the shortcut, as when the menu's Take Control took the press. Pure.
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

  // The modifiers a shortcut's chord is told by, without Fn, which no modifier key's own press shows.
  private static let chordModifiers: Modifiers = [.command, .control, .option, .shift]

  // The shortcut's key, from its press caught here to its up.
  private var held: UInt16?
  // The keys whose press was seen here and not caught, which come up as they went down.
  private var seen: Set<UInt16> = []

  /// A key went down.
  ///
  /// - Parameters:
  ///   - code: Its code.
  ///   - modifiers: The modifiers it goes with.
  ///   - shortcut: The control shortcut.
  /// - Returns: What it does.
  mutating func down(_ code: UInt16, modifiers: Modifiers, shortcut: ControlShortcut) -> Outcome {
    guard shortcut.matches(code, modifiers) else {
      // A fresh press of the shortcut's key alone is that key's own.
      if held == code {
        held = nil
      }
      seen.insert(code)
      return .other
    }
    seen.remove(code)
    held = code
    return .toggle
  }

  /// A key came up.
  ///
  /// - Parameters:
  ///   - code: Its code.
  ///   - modifiers: The modifiers it goes with.
  ///   - shortcut: The control shortcut.
  /// - Returns: What it does.
  mutating func up(_ code: UInt16, modifiers: Modifiers, shortcut: ControlShortcut) -> Outcome {
    if held == code {
      held = nil
      return .swallow
    }
    if seen.remove(code) != nil {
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
    let chord = shortcut.modifiers.intersection(Self.chordModifiers)
    guard !chord.isEmpty, held.isSuperset(of: chord) else {
      return true
    }
    guard self.held != shortcut.keyCode else {
      return false
    }
    self.held = shortcut.keyCode
    return true
  }

  /// No key's up comes here any more, as the view stopped taking the keys.
  mutating func forget() {
    held = nil
    seen = []
  }
}
