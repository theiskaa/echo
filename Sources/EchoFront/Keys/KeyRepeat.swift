import EchoWire

/// A held key repeating, as the shared Mac's own keyboard repeats it. A device's keys give a held key one press and no
/// repeats it may send, and the shared Mac makes none of its own: it marks as a repeat each down for a key already down
/// there. So the viewer sends the downs again: the newest key held repeats, with the modifiers held now, at the shared
/// Mac's pace, until its up, a new key, or a let go. Pure.
package nonisolated struct KeyRepeat: Equatable {
  private var code: UInt16?
  private var modifiers: Modifiers = []

  /// How a key repeats: the shared Mac's own, as it last said. A new pace takes effect from the repeat after the one
  /// already due, and off stops the key repeating.
  package var pace = KeyRepeatPace.standard {
    didSet {
      if !pace.repeats {
        stop()
      }
    }
  }

  /// When the next repeat goes, on the clock the keys came on; nil while no key repeats.
  package private(set) var next: Duration?

  /// Nothing repeats yet, at macOS's own pace.
  package init() {}

  /// A key went to the Mac. A key going down starts repeating, unless it is one that goes once or the shared Mac
  /// repeats no key, and no key before it repeats any more; its up stops it. A modifier key or Caps Lock never repeats
  /// nor stops one: what repeats goes with the modifiers it leaves held, as a Mac's repeats do.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - now: When it went.
  ///   - repeats: Whether it repeats while held.
  package mutating func note(_ key: Key, at now: Duration, repeats: Bool = true) {
    if KeyCode.isModifier(key.code) {
      modifiers = key.modifiers
    } else if key.down, !repeats || !pace.repeats {
      stop()
    } else if key.down {
      code = key.code
      modifiers = key.modifiers
      next = now + pace.delay
    } else if key.code == code {
      stop()
    }
  }

  /// Nothing repeats any more: everything was let go, as when the picture stopped taking the keys.
  package mutating func stop() {
    code = nil
    next = nil
  }

  /// The repeat due by `now`, if one is. Repeats missed while this device was busy are skipped, never sent together: a
  /// Mac's own keyboard never sends a burst of them.
  ///
  /// - Parameter now: The time now, on the keys' clock.
  /// - Returns: The key going down again.
  package mutating func fire(at now: Duration) -> Key? {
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
