import EchoWire

/// A held key repeating, as a Mac's own keyboard repeats it. iPadOS gives a held key one press and no repeats, and the
/// shared Mac makes none of its own: it marks as a repeat each down for a key already down there. So this device sends
/// the downs again: the newest key held repeats, with the modifiers held now, at the pace the person chose
/// (``KeyRepeatPace``), until its up, a new key, or a let go.
nonisolated struct KeyRepeat: Equatable {
  private var code: UInt16?
  private var modifiers: Modifiers = []
  private var pace = KeyRepeatPace.standard

  /// When the next repeat goes, on the clock the keys came on; nil while no key repeats.
  private(set) var next: Duration?

  /// A key went to the Mac. A key going down starts repeating, unless it is one that goes once, and no key before it
  /// repeats any more; its up stops it. A modifier key or Caps Lock never repeats nor stops one: what repeats goes with
  /// the modifiers it leaves held, as a Mac's repeats do.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - now: When it went.
  ///   - repeats: Whether it repeats while held.
  ///   - pace: How it repeats.
  mutating func note(_ key: Key, at now: Duration, repeats: Bool = true, pace: KeyRepeatPace = .standard) {
    if ModifierKeys.isModifier(key.code) {
      modifiers = key.modifiers
    } else if key.down, !repeats {
      stop()
    } else if key.down {
      code = key.code
      modifiers = key.modifiers
      self.pace = pace
      next = now + pace.delay
    } else if key.code == code {
      stop()
    }
  }

  /// Nothing repeats any more: everything was let go, as when the stage stopped being key.
  mutating func stop() {
    code = nil
    next = nil
  }

  /// The repeat due by `now`, if one is. Repeats missed while this device was busy are skipped, never sent together: a
  /// Mac's own keyboard never sends a burst of them.
  ///
  /// - Parameter now: The time now, on the keys' clock.
  /// - Returns: The key going down again.
  mutating func fire(at now: Duration) -> Key? {
    guard let code, let due = next, now >= due else {
      return nil
    }
    var following = due + pace.interval
    while following <= now {
      following += pace.interval
    }
    next = following
    return Key(code: code, down: true, modifiers: modifiers)
  }
}
