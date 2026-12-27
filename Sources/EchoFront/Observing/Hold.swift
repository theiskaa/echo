/// One wait at a time, after which something happens unless a newer wait or a stop came first: how a note, a banner
/// or a card holds for a moment before it goes.
@MainActor
package final class Hold {
  private let pause: (Duration) async throws -> Void
  /// The wait under way, read so a test can wait until the one it saw has acted or given up.
  private(set) var waiting: Task<Void, Never>?

  /// Creates a hold with no wait under way.
  ///
  /// - Parameter pause: Waits for a while, or throws once cancelled; the real clock unless given.
  package init(pause: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
    self.pause = pause
  }

  /// Creates a hold with no wait under way, whose waits are on a clock.
  ///
  /// - Parameter clock: What its waits are timed on.
  package convenience init(on clock: any Clock<Duration>) {
    self.init { try await clock.sleep(for: $0) }
  }

  isolated deinit {
    waiting?.cancel()
  }

  /// Whether a wait is under way.
  package var isHolding: Bool {
    waiting != nil
  }

  /// Waits, then acts, in place of any wait under way, which then never acts.
  ///
  /// - Parameters:
  ///   - duration: How long to wait.
  ///   - then: What happens once the time has passed, unless a newer wait or a stop came first.
  package func start(for duration: Duration, then: @escaping () -> Void) {
    waiting?.cancel()
    // Unstructured: the hold's one wait, cancelled by the next wait, by `stop()`, or as the hold goes.
    waiting = Task { [weak self, pause] in
      // A wait that ended just as it was cancelled must not act on what replaced it.
      guard (try? await pause(duration)) != nil, !Task.isCancelled else {
        return
      }
      self?.waiting = nil
      then()
    }
  }

  /// Ends the wait under way, which then never acts.
  package func stop() {
    waiting?.cancel()
    waiting = nil
  }
}
