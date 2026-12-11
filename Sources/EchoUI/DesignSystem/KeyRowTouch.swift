/// A touch on a key in a middle of the keys row that scrolls, where a key can't go down as the finger lands, or every
/// scroll would press one. The landing is told at once, so the key shows pressed and a modifier waiting there becomes a
/// hold as soon as another input comes. A touch that lifts before ``KeyRowLayout/hold`` is a tap: the key goes down
/// and up at the lift. One that stays that long is a hold: the key goes down then, and up at the lift. One the scroll
/// takes, or the system, sends nothing, or the up of a key it put down, never a tap. One that lands while the middle
/// still moves only stops it, and one on a key cut at the edge only brings that key into view at the lift. Pure: the
/// scroll view decides what is a scroll, and this what is a press.
struct KeyRowTouch: Equatable {
  /// What the touch is now.
  enum Phase: Equatable {
    /// No finger is on a key.
    case none
    /// A finger landed on the key and its press waits for the lift or the hold.
    case waiting(KeyRowKey)
    /// The finger stayed: the key is down.
    case held(KeyRowKey)
    /// The finger landed while the middle moved, which it stopped: nothing it does presses.
    case stopping
    /// The finger landed on the key cut at the edge, which it brings into view at the lift.
    case cut(KeyRowKey)
  }

  /// What the touch is now.
  private(set) var phase = Phase.none

  /// Whether a key of the middle is down under the finger, when the middle doesn't scroll.
  var holds: Bool {
    if case .held = phase {
      return true
    }
    return false
  }

  /// A finger landed on a key.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - moving: Whether the middle was still moving, coasting or settling.
  ///   - cut: Whether the key shows only in part, cut at the edge.
  /// - Returns: What the row sends.
  mutating func land(_ key: KeyRowKey, moving: Bool, cut: Bool) -> [KeyRowEvent] {
    if moving {
      phase = .stopping
      return []
    }
    if cut {
      phase = .cut(key)
      return []
    }
    phase = .waiting(key)
    return [.landed(key)]
  }

  /// The finger stayed still on its key for ``KeyRowLayout/hold``: a waiting key goes down.
  ///
  /// - Returns: What the row sends.
  mutating func stayed() -> [KeyRowEvent] {
    guard case .waiting(let key) = phase else {
      return []
    }
    phase = .held(key)
    return [.press(key)]
  }

  /// The finger lifted on its key: a tap goes down and up, a hold comes up.
  ///
  /// - Returns: What the row sends, and the key cut at the edge to bring into view, if it was on one.
  mutating func lift() -> (events: [KeyRowEvent], reveal: KeyRowKey?) {
    defer { phase = .none }
    switch phase {
    case .waiting(let key): return ([.press(key), .lift(key)], nil)
    case .held(let key): return ([.lift(key)], nil)
    case .cut(let key): return ([], key)
    case .none, .stopping: return ([], nil)
    }
  }

  /// The touch ended with no lift on its key: the scroll took it, or the system. A key it put down comes up, and a key
  /// still waiting is let go of, never pressed.
  ///
  /// - Returns: What the row sends.
  mutating func end() -> [KeyRowEvent] {
    defer { phase = .none }
    switch phase {
    case .waiting(let key), .held(let key): return [.cancel(key)]
    case .none, .stopping, .cut: return []
    }
  }
}
