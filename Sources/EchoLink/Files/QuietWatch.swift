import Synchronization

/// Whether a sender waiting on its receiver, for credit or for its last word, has heard nothing for a whole
/// ``FileSending/quietLimit``: a receiver that stops answering while its link still answers the clock would otherwise
/// hold the transfer, and every one behind it, for good. Each wait and each message heard is counted, so a wait is
/// quiet only when the count stood still all that time.
final class QuietWatch: Sendable {
  private let state = Mutex<(count: Int, waiting: Bool)>((0, false))

  /// Nothing waited on yet.
  init() {}

  /// The receiver said something.
  func heard() {
    state.withLock { $0.count += 1 }
  }

  /// The sender begins to wait on the receiver.
  func begin() {
    state.withLock { state in
      state.count += 1
      state.waiting = true
    }
  }

  /// The sender stopped waiting.
  func end() {
    state.withLock { $0.waiting = false }
  }

  /// Whether a wait is under way with nothing heard, and no wait begun, since the count stood at `count`.
  ///
  /// - Parameter count: The count as the watch told it.
  /// - Returns: Whether it is.
  func isQuiet(_ count: Int) -> Bool {
    state.withLock { $0.waiting && $0.count == count }
  }

  /// Watches until its task is cancelled: each `limit`, a wait under way all that time with nothing heard is told.
  ///
  /// - Parameters:
  ///   - limit: How long a wait may hear nothing.
  ///   - pause: Waits out `limit`.
  ///   - quiet: Told the count a wait that heard nothing stood at.
  func watch(
    every limit: Duration,
    pause: @Sendable (Duration) async throws -> Void,
    quiet: (Int) -> Void
  ) async {
    while true {
      let seen = state.withLock { $0 }
      guard (try? await pause(limit)) != nil else {
        return
      }
      if seen.waiting, isQuiet(seen.count) {
        quiet(seen.count)
      }
    }
  }
}
