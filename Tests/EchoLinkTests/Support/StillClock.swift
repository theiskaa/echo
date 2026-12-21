import EchoTestClock
import Synchronization

/// A clock that stands still until the test moves it on, on which a sleep only lets other tasks run: a wait that polls
/// on it polls as often as it is let, and its time passes only with what the test says takes time, such as a save.
///
/// A class, as everything holding the clock reads one time, and not an actor, as a clock's `now` is read without a
/// wait.
final class StillClock: Clock, Sendable {
  typealias Instant = ManualClock.Instant

  private let offset = Mutex(Duration.zero)

  var now: Instant {
    Instant(offset: offset.withLock { $0 })
  }

  var minimumResolution: Duration {
    .zero
  }

  /// Moves the clock on.
  ///
  /// - Parameter duration: How far.
  func advance(by duration: Duration) {
    offset.withLock { $0 += duration }
  }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    try Task.checkCancellation()
    await Task.yield()
  }
}
