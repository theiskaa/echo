/// The control shortcut's key from its press to its key up, which stays this Mac's: it switches control once however
/// long it is held, and neither its repeats nor its key up go to the other Mac, however its modifiers went meanwhile.
/// Only the key's first down makes it the shortcut's: a key whose down went as itself stays itself, though modifiers
/// pressed after it make its repeats look like the shortcut, so its up always goes.
nonisolated struct ShortcutPress: Equatable, Sendable {
  private var held: UInt16?

  /// Whether the shortcut's key is down, from its press to its key up.
  var isHeld: Bool {
    held != nil
  }

  /// The shortcut went down.
  ///
  /// - Parameters:
  ///   - keyCode: Its key.
  ///   - isRepeat: Whether the key is repeating, held down.
  /// - Returns: Whether control switches: once for each press, and never for a repeat.
  mutating func pressed(_ keyCode: UInt16, isRepeat: Bool) -> Bool {
    guard !isRepeat else {
      return false
    }
    held = keyCode
    return true
  }

  /// A key went down afresh as itself, as the ⌘V that pastes does: a shortcut's key whose up was missed is that key's
  /// own from now, so its up goes.
  ///
  /// - Parameter keyCode: The key.
  mutating func fresh(_ keyCode: UInt16) {
    if keyCode == held {
      held = nil
    }
  }

  /// Whether a key event goes to the other Mac. The shortcut's key, once pressed, doesn't until it has come up; a
  /// fresh press of that key is its own, and goes.
  ///
  /// - Parameters:
  ///   - keyCode: The key.
  ///   - down: Whether it went down.
  ///   - isRepeat: Whether the key is repeating, held down.
  /// - Returns: Whether the other Mac gets it.
  mutating func sends(_ keyCode: UInt16, down: Bool, isRepeat: Bool) -> Bool {
    guard keyCode == held else {
      return true
    }
    if down, isRepeat {
      return false
    }
    held = nil
    return down
  }
}
