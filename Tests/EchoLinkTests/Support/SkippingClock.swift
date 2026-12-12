import Synchronization

/// A clock on which a sleep takes no time: it returns at once, with the clock moved on to the sleep's end unless it was
/// past it already, so a wait that polls on one task runs through its whole time at once with no real clock. Sleeps on
/// tasks running side by side aren't put in any order: each only moves the clock on, never back.
///
/// A class, as everything holding the clock reads one time, and not an actor, as a clock's `now` is read without a
/// wait.
final class SkippingClock: Clock, Sendable {
  struct Instant: InstantProtocol {
    let offset: Duration

    func advanced(by duration: Duration) -> Instant {
      Instant(offset: offset + duration)
    }

    func duration(to other: Instant) -> Duration {
      other.offset - offset
    }

    static func < (left: Instant, right: Instant) -> Bool {
      left.offset < right.offset
    }
  }

  private let offset = Mutex(Duration.zero)

  var now: Instant {
    Instant(offset: offset.withLock { $0 })
  }

  var minimumResolution: Duration {
    .zero
  }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    try Task.checkCancellation()
    offset.withLock { $0 = max($0, deadline.offset) }
  }
}
