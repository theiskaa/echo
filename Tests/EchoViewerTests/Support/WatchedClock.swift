import EchoTestSupport
import Synchronization
import Testing

/// A ``ManualClock`` that knows how long each of its sleepers asked to sleep, so a test waits for the very loops it
/// moves to be asleep, as the session's probe, stats and silence loops, rather than for a number of sleepers that any
/// other, such as a picture waiting for its time, would change. A class, as its `Mutex` can't be copied.
final class WatchedClock: Clock, Sendable {
  typealias Instant = ManualClock.Instant

  private struct Sleeper {
    let until: Instant
    let asked: Duration
  }

  private struct State {
    var sleepers: [Int: Sleeper] = [:]
    var next = 0
  }

  private let clock = ManualClock()
  private let state = Mutex(State())
  private let changes = Told<Void>()

  /// The current moment.
  var now: Instant {
    clock.now
  }

  /// Exact: the clock only moves when told.
  var minimumResolution: Duration {
    clock.minimumResolution
  }

  /// Waits until the clock is advanced to `deadline`, or the task is cancelled, known meanwhile by how long it asked.
  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    let asked = clock.now.duration(to: deadline)
    let id = state.withLock { state in
      state.next += 1
      state.sleepers[state.next] = Sleeper(until: deadline, asked: asked)
      return state.next
    }
    changes.record(())
    defer {
      state.withLock { _ = $0.sleepers.removeValue(forKey: id) }
    }
    try await clock.sleep(until: deadline, tolerance: tolerance)
  }

  /// Moves the clock on, waking every sleeper whose time has come.
  func advance(by duration: Duration) {
    let now = clock.now.advanced(by: duration)
    state.withLock { state in
      state.sleepers = state.sleepers.filter { $0.value.until > now }
    }
    clock.advance(by: duration)
  }

  /// Waits until a task sleeps for each of these lengths, as asked when it began; fails the test where it waited
  /// when they never all do.
  ///
  /// - Parameters:
  ///   - durations: How long each sleeper waited for asked to sleep.
  ///   - sourceLocation: Where the test waited.
  func until(asleep durations: Duration..., sourceLocation: SourceLocation = #_sourceLocation) async {
    await changes.until(sourceLocation: sourceLocation) { [self] in
      let asked = state.withLock { $0.sleepers.values.map(\.asked) }
      return durations.allSatisfy { duration in asked.contains(duration) }
    }
  }
}
