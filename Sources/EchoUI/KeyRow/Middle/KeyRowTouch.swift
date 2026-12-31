import SwiftUI

/// The touches on keys in a middle of the keys row that scrolls, where a key can't go down as the finger lands, or
/// every scroll would press one. Each key's touch is its own, so two fingers never trade keys. The landing is told at
/// once, so the key shows pressed and a modifier waiting there becomes a hold as soon as another input comes. A touch
/// that lifts before ``KeyRowLayout/hold`` is a tap: the key goes down and up at the lift, also where the landing was
/// never seen. One on a modifier or a key that repeats that stays that long is a hold: the key goes down then, so a
/// modifier types nothing and a repeating key repeats, and up at the lift; one on any other key waits for its lift
/// however long it stays. Holding never keeps the middle still: a finger that moves past the scroll's slop, rested or
/// not, scrolls it, and the scroll taking a touch sends nothing, or the up of a key it put down, never a tap. One that
/// lands while the middle still moves only stops it. On ⌘ the device's slide beside the key's button
/// (``KeyRowSlideFeed``) times the hold from the landing and, once it is held, has the touch: it tells where the finger
/// landed and is, so only a still hold opens the panel of the Mac's commands, and where it lifts, so the lift picks the
/// command under it. Until the panel opens the scroll can still take the touch from the button; once it is open the
/// middle stands still, and the button, which lets go of a finger that leaves it, tells nothing more. Pure: the scroll
/// view decides what is a scroll, and this what is a press.
struct KeyRowTouch: Equatable {
  /// What a key's touch is now.
  enum Phase: Equatable {
    /// The finger landed and the key's press waits for the lift or the hold.
    case waiting
    /// The finger stayed: the key is down.
    case held
    /// The finger landed while the middle moved, which it stopped: nothing it does presses.
    case stopping
    /// The finger stayed for the hold its slide timed, so the key is down and the slide has the touch. Whether the
    /// key's button told its lift already, which then tells nothing more.
    case sliding(lifted: Bool)
    /// The slide told how the touch ended, and the key's button's lift, still to come, tells nothing.
    case slid
  }

  /// Each touched key's touch.
  private(set) var phases: [KeyRowKey: Phase] = [:]

  /// A finger landed on a key.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - moving: Whether the middle was still moving, coasting or settling.
  /// - Returns: What the row sends.
  mutating func land(_ key: KeyRowKey, moving: Bool) -> [KeyRowEvent] {
    // A finger sliding from the key back onto it is no landing: its slide still has it.
    if case .sliding = phases[key] {
      return []
    }
    let phase = Self.phase(moving: moving)
    phases[key] = phase
    return phase == .waiting ? [.landed(key)] : []
  }

  /// The finger on a key stayed still for ``KeyRowLayout/hold``: a waiting key that holds (``KeyRowKey/holds``), as a
  /// modifier or a key that repeats, goes down; any other key goes on waiting for its lift, so a scroll that takes the
  /// touch after the rest types nothing.
  ///
  /// - Returns: What the row sends.
  mutating func stayed(_ key: KeyRowKey) -> [KeyRowEvent] {
    guard phases[key] == .waiting, key.holds else {
      return []
    }
    phases[key] = .held
    return [.press(key)]
  }

  /// Whether a finger on ⌘ has its slide, which the middle stands still for while the panel of the Mac's commands is
  /// open, so the finger can slide onto a command.
  var slides: Bool {
    phases.values.contains { phase in
      if case .sliding = phase {
        return true
      }
      return false
    }
  }

  /// The key's slide told a change: the hold, from the landing, puts the key down and gives the slide the touch, which
  /// tells where the finger landed and where it is, so a finger that moved since it landed is no still hold; then where
  /// it moves; then where it lifts, which picks the command under it, or the system taking it, which picks none. A
  /// touch the scroll took, or a key not waiting, has nothing to tell.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - change: What the slide told.
  /// - Returns: What the row sends.
  mutating func slide(_ key: KeyRowKey, _ change: KeyRowSlideChange) -> [KeyRowEvent] {
    switch (phases[key], change) {
    case (.waiting, .held(let landing, let now)):
      phases[key] = .sliding(lifted: false)
      return [.press(key), .moved(key, landing), .moved(key, now)]
    case (.sliding, .moved(let point)):
      return [.moved(key, point)]
    case (.sliding(let lifted), .lifted(let point)):
      phases[key] = lifted ? nil : .slid
      return [.moved(key, point), .lift(key)]
    case (.sliding(let lifted), .taken):
      phases[key] = lifted ? nil : .slid
      return [.cancel(key)]
    default:
      return []
    }
  }

  /// The finger on a key lifted on it: a tap goes down and up, a hold comes up. A lift whose landing wasn't seen is
  /// judged as a landing now would be.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - moving: Whether the middle is moving.
  /// - Returns: What the row sends.
  mutating func lift(_ key: KeyRowKey, moving: Bool) -> [KeyRowEvent] {
    switch phases.removeValue(forKey: key) ?? Self.phase(moving: moving) {
    case .waiting: [.press(key), .lift(key)]
    case .held: [.lift(key)]
    case .stopping, .slid: []
    case .sliding:
      // The slide tells the lift, where the finger lifts.
      liftedFirst(key)
    }
  }

  /// The touch on a key ended with no lift: the scroll took it, or the system. A key it put down comes up, and a key
  /// still waiting is let go of, never pressed. Once the panel of the Mac's commands is open, or the button's lift
  /// came, a touch its slide has goes on: the slide tells its end.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - panel: Whether the panel of the Mac's commands is open.
  /// - Returns: What the row sends.
  mutating func end(_ key: KeyRowKey, panel: Bool = false) -> [KeyRowEvent] {
    switch phases[key] {
    case .slid:
      return []
    case .sliding(let lifted) where panel || lifted:
      return []
    case .waiting, .held, .sliding:
      phases[key] = nil
      return [.cancel(key)]
    case .stopping, nil:
      phases[key] = nil
      return []
    }
  }

  // The key's button told the lift of a touch its slide has, which tells it in turn.
  private mutating func liftedFirst(_ key: KeyRowKey) -> [KeyRowEvent] {
    phases[key] = .sliding(lifted: true)
    return []
  }

  // What a touch landing now is.
  private static func phase(moving: Bool) -> Phase {
    moving ? .stopping : .waiting
  }
}
