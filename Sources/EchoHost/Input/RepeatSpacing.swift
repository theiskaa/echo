import EchoWire

/// How often a held key's repeats are posted here: never faster than this Mac's own interval between repeats, give or
/// take half of one for the link's jitter, and none while repeats are off. Repeats that bunched up on the way, in the
/// link or behind something slow, so never land as a burst. A key's first down starts its count, the first repeat due
/// after the shorter of the delay and the interval. Pure.
struct RepeatSpacing: Equatable {
  /// How a held key repeats here; nil until it was read, when nothing is held back.
  var pace: KeyRepeatPace?
  // For each key down, when its next repeat may go.
  private var due: [UInt16: Duration] = [:]

  /// A key went down here for the first time since it was up.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - now: When.
  mutating func down(_ code: UInt16, at now: Duration) {
    due[code] = now + (pace.map { min($0.delay, $0.interval) } ?? .zero)
  }

  /// Whether a repeat of a key goes now; one that goes counts the next from its slot, or from now when it came late.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - now: When it came to be posted.
  /// - Returns: Whether it goes.
  mutating func allows(_ code: UInt16, at now: Duration) -> Bool {
    guard let pace else {
      return true
    }
    guard pace.repeats else {
      return false
    }
    let slack = pace.interval / 2
    let slot = due[code] ?? now
    guard now >= slot - slack else {
      return false
    }
    due[code] = max(slot, now) + pace.interval
    return true
  }

  /// A key came up.
  ///
  /// - Parameter code: The key.
  mutating func up(_ code: UInt16) {
    due[code] = nil
  }

  /// Everything was let go.
  mutating func letGo() {
    due = [:]
  }
}
