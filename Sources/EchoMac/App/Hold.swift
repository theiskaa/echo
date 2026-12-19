/// One wait at a time, after which something happens unless a newer wait or a stop came first: how a note, a banner
/// or a card holds for a moment before it goes.
final class Hold {
  private let pause: (Duration) async throws -> Void
  private var waiting: Task<Void, Never>?

  /// Creates a hold with no wait under way.
  ///
  /// - Parameter pause: Waits for a while, or throws once cancelled; the real clock unless given.
  init(pause: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
    self.pause = pause
  }

  /// Whether a wait is under way.
  var isHolding: Bool {
    waiting != nil
  }

  /// Waits, then acts, in place of any wait under way, which then never acts.
  ///
  /// - Parameters:
  ///   - duration: How long to wait.
  ///   - then: What happens once the time has passed, unless a newer wait or a stop came first.
  func start(for duration: Duration, then: @escaping () -> Void) {
    waiting?.cancel()
    // Unstructured: the hold's one wait, cancelled by the next wait or by `stop()`, and acting only while it stands.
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
  func stop() {
    waiting?.cancel()
    waiting = nil
  }
}
