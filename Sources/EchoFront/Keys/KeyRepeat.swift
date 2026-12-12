import EchoWire

/// A held key repeating, as the shared Mac's own keyboard repeats it. A device's keys give a held key one press and no
/// repeats it may send, and the shared Mac makes none of its own: it marks as a repeat each down for a key already down
/// there. So the viewer sends the downs again: the newest key held repeats, with the modifiers held now, at the shared
/// Mac's pace, until its up, a new key, or a let go. The pace is held within what macOS's own Keyboard settings allow,
/// so no shared Mac makes a viewer send more. A ⌘ pressed while a key repeats stops it, as that key with ⌘ would be a
/// shortcut a new press makes: so a ⌘V held, however it began, pastes once, on every viewer. Pure.
package nonisolated struct KeyRepeat: Equatable {
  // The key held: its code, whether its own down carried Fn, and when it went down.
  private struct Held: Equatable {
    let code: UInt16
    let function: Bool
    let since: Duration
  }

  /// The shortest wait before a held key first repeats that macOS allows: Delay Until Repeat's shortest step in
  /// System Settings, 15 ticks of 15 ms.
  package static let shortestDelay = Duration.milliseconds(225)
  /// The shortest gap between repeats that macOS allows: Key Repeat Rate's fastest step in System Settings, 2 ticks of
  /// 15 ms.
  package static let shortestInterval = Duration.milliseconds(30)

  private var held: Held?
  // The modifiers held now, but Fn, which only a key whose own down carried it repeats with.
  private var modifiers: Modifiers = []
  // When the newest repeat was due; nil before the first.
  private var last: Duration?

  /// How a key repeats: the shared Mac's own, as it last said. A new pace takes effect at once for the key held, its
  /// next repeat timed again from its down or its last repeat; off stops the repeats, and on again starts them.
  package var pace = KeyRepeatPace.standard {
    didSet {
      schedule()
    }
  }

  /// When the next repeat goes, on the clock the keys came on; nil while no key repeats.
  package private(set) var next: Duration?

  /// Nothing repeats yet, at macOS's own pace.
  package init() {}

  /// A key went to the Mac. A key going down repeats from now, unless it is one that goes once, and no key before it
  /// repeats any more; its up stops it. A modifier key or Caps Lock never repeats: what repeats goes with the modifiers
  /// it leaves held, as a Mac's repeats do, but for ⌘ going down, which stops the repeats.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - now: When it went.
  ///   - repeats: Whether it repeats while held.
  package mutating func note(_ key: Key, at now: Duration, repeats: Bool = true) {
    let others = key.modifiers.subtracting(.function)
    if KeyCode.isModifier(key.code) {
      if others.contains(.command), !modifiers.contains(.command) {
        stop()
      }
      modifiers = others
    } else if key.down {
      stop()
      modifiers = others
      if repeats {
        held = Held(code: key.code, function: key.modifiers.contains(.function), since: now)
        schedule()
      }
    } else if key.code == held?.code {
      stop()
    }
  }

  /// A key came up that never went to the Mac, as the control shortcut's: it stops repeating, if it was the key held.
  ///
  /// - Parameter code: The key.
  package mutating func lifted(_ code: UInt16) {
    if code == held?.code {
      stop()
    }
  }

  /// Nothing repeats any more: everything was let go, as when the picture stopped taking the keys.
  package mutating func stop() {
    held = nil
    last = nil
    next = nil
  }

  /// The repeat due by `now`, if one is. Repeats missed while this device was busy are skipped, never sent together: a
  /// Mac's own keyboard never sends a burst of them. However many were missed, they are counted at once.
  ///
  /// - Parameter now: The time now, on the keys' clock.
  /// - Returns: The key going down again.
  package mutating func fire(at now: Duration) -> Key? {
    guard let held, let due = next, now >= due else {
      return nil
    }
    let interval = Self.interval(pace)
    let behind = (now - due) / interval
    let missed = Int(behind.rounded(.down))
    let newest = due + interval * missed
    last = newest
    next = newest + interval
    return Key(code: held.code, down: true, modifiers: held.function ? modifiers.union(.function) : modifiers)
  }

  // When the key held repeats next at this pace: the delay after its down, then the interval after its last repeat.
  private mutating func schedule() {
    guard let held, pace.repeats else {
      next = nil
      return
    }
    next = last.map { $0 + Self.interval(pace) } ?? held.since + max(pace.delay, Self.shortestDelay)
  }

  private static func interval(_ pace: KeyRepeatPace) -> Duration {
    max(pace.interval, shortestInterval)
  }
}
