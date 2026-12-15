import SwiftUI

/// The touches on keys in a middle of the keys row that scrolls, where a key can't go down as the finger lands, or
/// every scroll would press one. Each key's touch is its own, so two fingers never trade keys. The landing is told at
/// once, so the key shows pressed and a modifier waiting there becomes a hold as soon as another input comes. A touch
/// that lifts before ``KeyRowLayout/hold`` is a tap: the key goes down and up at the lift, also where the landing was
/// never seen. One on a modifier or a key that repeats that stays that long is a hold: the key goes down then, so a
/// modifier types nothing and a repeating key repeats, and up at the lift; one on any other key waits for its lift
/// however long it stays. Holding never keeps the middle still: a finger that moves past the scroll's slop, rested or
/// not, scrolls it, and the scroll taking a touch sends nothing, or the up of a key it put down, never a tap. One that
/// lands while the middle still moves only stops it, and one on a key cut at the edge only brings that key into view at
/// the lift. Once a hold of ⌘ has opened the panel of the Mac's commands, the finger slides to one as it does where the
/// row fits: the middle stands still under it, the key's slide tells where it is and its lift, and the key's button,
/// which lets go of a finger that leaves it, tells nothing more. Pure: the scroll view decides what is a scroll, and
/// this what is a press.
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
    /// The finger held the key until the panel of the Mac's commands opened, and slides to one: the key's slide tells
    /// where it is and its lift. Whether the key's button still has the finger, as it lets go of one that leaves it.
    case sliding(button: Bool)
    /// The slide told how the touch ended, and the key's button, which still has the finger, tells nothing as it lets
    /// go.
    case slid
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

  /// Whether a finger holds a key down, or slides to a command from one, which the middle stands still for while the
  /// panel of the Mac's commands is open, so the finger can slide onto it.
  var holds: Bool {
    phases.values.contains { phase in
      switch phase {
      case .held, .sliding: true
      case .waiting, .stopping, .cut, .slid: false
      }
    }
  }

  /// The finger on a key moved, as the key's slide tells: on a key it holds down, where it is goes, so a hold of ⌘ that
  /// opened the panel of the Mac's commands can slide to one, and once the panel is open the slide has the finger.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - point: Where the finger is, in the row's room.
  ///   - panel: Whether the panel of the Mac's commands is open.
  /// - Returns: What the row sends.
  mutating func slide(_ key: KeyRowKey, to point: CGPoint, panel: Bool) -> [KeyRowEvent] {
    switch phases[key] {
    case .held:
      if panel {
        phases[key] = .sliding(button: true)
      }
      return [.moved(key, point)]
    case .sliding:
      return [.moved(key, point)]
    case .waiting, .stopping, .cut, .slid, nil:
      return []
    }
  }

  /// The key's slide ended: a finger sliding to a command lifted, which picks the command under it, or the system took
  /// it, which picks none.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - lifted: Whether the finger lifted, rather than being taken.
  /// - Returns: What the row sends.
  mutating func slid(_ key: KeyRowKey, lifted: Bool) -> [KeyRowEvent] {
    guard case .sliding(let button) = phases[key] else {
      return []
    }
    phases[key] = button ? .slid : nil
    return [lifted ? .lift(key) : .cancel(key)]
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
    case .stopping, .slid: ([], nil)
    case .sliding:
      // The slide tells the lift.
      (letGo(key), nil)
    }
  }

  /// The touch on a key ended with no lift on it: the scroll took it, or the system. A key it put down comes up, and a
  /// key still waiting is let go of, never pressed.
  ///
  /// - Returns: What the row sends.
  mutating func end(_ key: KeyRowKey) -> [KeyRowEvent] {
    switch phases.removeValue(forKey: key) {
    case .waiting, .held: [.cancel(key)]
    case .stopping, .cut, .slid, nil: []
    case .sliding:
      // The slide still has the finger, and tells its end.
      letGo(key)
    }
  }

  // The key's button let go of the finger sliding from it, which its slide still has.
  private mutating func letGo(_ key: KeyRowKey) -> [KeyRowEvent] {
    phases[key] = .sliding(button: false)
    return []
  }

  // What a touch landing now is.
  private static func phase(moving: Bool, cut: Bool) -> Phase {
    moving ? .stopping : cut ? .cut : .waiting
  }
}
