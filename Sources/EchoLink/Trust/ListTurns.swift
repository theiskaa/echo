import Synchronization

/// One change at a time from this copy of Echo, in the order they came, so its own changes wait their turn here and
/// only one of them at a time waits for the lock another copy may hold; and when the last let the lock go, so the next
/// can leave it free a moment for another copy. A class, as every copy of the lock shares it.
final class ListTurns: Sendable {
  private struct State {
    var busy = false
    var waiting: [CheckedContinuation<Void, Never>] = []
    var lastLeft: Duration?
  }

  private let state = Mutex(State())

  /// Waits for this change's turn.
  ///
  /// - Returns: When the change before it let the lock go, on the lock's clock; nil for none yet.
  func take() async -> Duration? {
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      let now = state.withLock { state in
        guard state.busy else {
          state.busy = true
          return true
        }
        state.waiting.append(continuation)
        return false
      }
      if now {
        continuation.resume()
      }
    }
    return state.withLock { $0.lastLeft }
  }

  /// Ends this change's turn, handing it to the next change waiting.
  ///
  /// - Parameter left: When it let the lock go, on the lock's clock.
  func leave(at left: Duration) {
    let next = state.withLock { state -> CheckedContinuation<Void, Never>? in
      state.lastLeft = left
      guard !state.waiting.isEmpty else {
        state.busy = false
        return nil
      }
      return state.waiting.removeFirst()
    }
    next?.resume()
  }
}
