import Synchronization

/// A clock that moves only when a test advances it. The tests of the other modules have the same one in their shared
/// support, which these tests don't build with: it stands on a module this one is under.
final class ManualClock: Clock, Sendable {
  /// A moment on the clock.
  struct Instant: InstantProtocol {
    let offset: Duration

    /// The moment `duration` later.
    func advanced(by duration: Duration) -> Instant {
      Instant(offset: offset + duration)
    }

    /// The time from this moment to `other`.
    func duration(to other: Instant) -> Duration {
      other.offset - offset
    }

    /// Whether `left` comes first.
    static func < (left: Instant, right: Instant) -> Bool {
      left.offset < right.offset
    }
  }

  private struct Sleeper {
    let until: Instant
    let wake: CheckedContinuation<Void, any Error>
  }

  private let state = Mutex(
    (
      now: Instant(offset: .zero),
      sleepers: [Int: Sleeper](),
      next: 0,
      watchers: [CheckedContinuation<Void, Never>]()
    )
  )

  /// A clock at zero.
  init() {}

  /// The current moment.
  var now: Instant {
    state.withLock { $0.now }
  }

  /// Exact: the clock only moves when told.
  var minimumResolution: Duration {
    .zero
  }

  /// How many tasks sleep on it now.
  var sleeping: Int {
    state.withLock { $0.sleepers.count }
  }

  /// Returns once a task sleeps on it: at once when one already does.
  func untilSleeping() async {
    await withCheckedContinuation { (seen: CheckedContinuation<Void, Never>) in
      let now = state.withLock { state in
        guard state.sleepers.isEmpty else {
          return true
        }
        state.watchers.append(seen)
        return false
      }
      if now {
        seen.resume()
      }
    }
  }

  /// Waits until the clock is advanced to `deadline`, or the task is cancelled.
  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    let id = state.withLock { state in
      defer { state.next += 1 }
      return state.next
    }
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (wake: CheckedContinuation<Void, any Error>) in
        let (now, watchers) = state.withLock { state in
          guard deadline > state.now, !Task.isCancelled else {
            return (true, [CheckedContinuation<Void, Never>]())
          }
          state.sleepers[id] = Sleeper(until: deadline, wake: wake)
          defer { state.watchers = [] }
          return (false, state.watchers)
        }
        for seen in watchers {
          seen.resume()
        }
        if now {
          Task.isCancelled ? wake.resume(throwing: CancellationError()) : wake.resume()
        }
      }
    } onCancel: {
      let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
      sleeper?.wake.resume(throwing: CancellationError())
    }
  }

  /// Moves the clock on, waking every sleeper whose time has come.
  func advance(by duration: Duration) {
    let due = state.withLock { state in
      state.now = state.now.advanced(by: duration)
      let now = state.now
      let due = state.sleepers.filter { $0.value.until <= now }
      for id in due.keys {
        state.sleepers.removeValue(forKey: id)
      }
      return due.values.map(\.wake)
    }
    for wake in due {
      wake.resume()
    }
  }
}
