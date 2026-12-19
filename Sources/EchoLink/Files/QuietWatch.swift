import Synchronization

/// Whether a sender waiting on its receiver, for credit or for its last word, has heard nothing for as long as that
/// wait may last: a receiver that stops answering while its link still answers the clock would otherwise hold the
/// transfer, and every one behind it, for good. The watch looks a few times in each ``FileSending/quietLimit``, so a
/// wait is told quiet once it heard nothing for its whole length, and less than two looks later. Each wait and each
/// message heard is counted, so a wait told quiet is known for the one it was.
final class QuietWatch: Sendable {
  /// How many looks the watch takes in each quiet limit.
  static let looks = 6

  private struct State {
    var count = 0
    var waiting = false
    // The looks taken so far, the look after which the wait under way has heard nothing, and how many looks it may.
    var taken = 0
    var since = 0
    var allowed = QuietWatch.looks
  }

  private let state = Mutex(State())
  private let look: Duration

  /// Nothing waited on yet.
  ///
  /// - Parameter limit: The quiet limit, which the watch looks a few times in.
  init(limit: Duration = FileSending.quietLimit) {
    look = limit / Self.looks
  }

  /// The receiver said something.
  func heard() {
    state.withLock { state in
      state.count += 1
      state.since = state.taken + 1
    }
  }

  /// The sender begins to wait on the receiver.
  ///
  /// - Parameter limit: How long it may hear nothing.
  func begin(lasting limit: Duration = FileSending.quietLimit) {
    let looks = limit / look
    let allowed = Int(looks.rounded(.up))
    state.withLock { state in
      state.count += 1
      state.waiting = true
      state.since = state.taken + 1
      state.allowed = allowed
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

  /// Watches until its task is cancelled, a look at a time: a wait under way that heard nothing for as long as it may
  /// is told.
  ///
  /// - Parameters:
  ///   - pause: Waits out one look.
  ///   - quiet: Told the count a wait that heard nothing stood at.
  func watch(pause: @Sendable (Duration) async throws -> Void, quiet: (Int) -> Void) async {
    while (try? await pause(look)) != nil {
      let told = state.withLock { state -> Int? in
        state.taken += 1
        return state.waiting && state.taken - state.since >= state.allowed ? state.count : nil
      }
      if let told {
        quiet(told)
      }
    }
  }
}
