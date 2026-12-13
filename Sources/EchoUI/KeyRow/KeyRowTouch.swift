/// The touches on keys in a middle of the keys row that scrolls, where a key can't go down as the finger lands, or
/// every scroll would press one. Each key's touch is its own, so two fingers never trade keys. The landing is told at
/// once, so the key shows pressed and a modifier waiting there becomes a hold as soon as another input comes. A touch
/// that lifts before ``KeyRowLayout/hold`` is a tap: the key goes down and up at the lift, also where the landing was
/// never seen. One on a modifier or a key that repeats that stays that long is a hold: the key goes down then, so a
/// modifier types nothing and a repeating key repeats, and up at the lift; one on any other key waits for its lift
/// however long it stays. Holding never keeps the middle still: a finger that moves past the scroll's slop, rested or
/// not, scrolls it, and the scroll taking a touch sends nothing, or the up of a key it put down, never a tap. One that
/// lands while the middle still moves only stops it, and one on a key cut at the edge only brings that key into view at
/// the lift. Pure: the scroll view decides what is a scroll, and this what is a press.
struct KeyRowTouch: Equatable {
  /// What a key's touch is now.
  enum Phase: Equatable {
    /// The finger landed and the key's press waits for the lift or the hold.
    case waiting
    /// The finger stayed: the key is down.
    case held
    /// The finger landed while the middle moved, which it stopped: nothing it does presses.
    case stopping
    /// The finger landed on the key cut at the edge, which it brings into view at the lift.
    case cut
  }

  /// Each touched key's touch.
  private(set) var phases: [KeyRowKey: Phase] = [:]

  /// A finger landed on a key.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - moving: Whether the middle was still moving, coasting or settling.
  ///   - cut: Whether the key shows only in part, cut at the edge.
  /// - Returns: What the row sends.
  mutating func land(_ key: KeyRowKey, moving: Bool, cut: Bool) -> [KeyRowEvent] {
    let phase = Self.phase(moving: moving, cut: cut)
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

  /// The finger on a key lifted on it: a tap goes down and up, a hold comes up. A lift whose landing wasn't seen is
  /// judged as a landing now would be.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - moving: Whether the middle is moving.
  ///   - cut: Whether the key shows only in part.
  /// - Returns: What the row sends, and the key cut at the edge to bring into view, if it was on one.
  mutating func lift(_ key: KeyRowKey, moving: Bool, cut: Bool) -> (events: [KeyRowEvent], reveal: KeyRowKey?) {
    switch phases.removeValue(forKey: key) ?? Self.phase(moving: moving, cut: cut) {
    case .waiting: ([.press(key), .lift(key)], nil)
    case .held: ([.lift(key)], nil)
    case .cut: ([], key)
    case .stopping: ([], nil)
    }
  }

  /// The touch on a key ended with no lift on it: the scroll took it, or the system. A key it put down comes up, and a
  /// key still waiting is let go of, never pressed.
  ///
  /// - Returns: What the row sends.
  mutating func end(_ key: KeyRowKey) -> [KeyRowEvent] {
    switch phases.removeValue(forKey: key) {
    case .waiting, .held: [.cancel(key)]
    case .stopping, .cut, nil: []
    }
  }

  // What a touch landing now is.
  private static func phase(moving: Bool, cut: Bool) -> Phase {
    moving ? .stopping : cut ? .cut : .waiting
  }
}
