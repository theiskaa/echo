import Synchronization

/// Fires once, when a connection ends; everyone waiting then returns. A class, as its `Mutex` can't be copied, and not
/// an actor, as Network's state handler fires it, and a link is asked whether it has ended, where nothing can wait.
package final class Ending: Sendable {
  private struct State {
    var ended = false
    var waiting: [Int: CheckedContinuation<Void, Never>] = [:]
    var next = 0
  }

  private let state = Mutex(State())

  /// A connection not yet ended.
  package init() {}

  /// Whether the connection has ended.
  package var hasEnded: Bool {
    state.withLock { $0.ended }
  }

  /// Whether anyone waits for it to end now.
  package var isWaitedOn: Bool {
    state.withLock { !$0.waiting.isEmpty }
  }

  /// Marks the connection ended.
  ///
  /// - Returns: Whether this call ended it, rather than an earlier one.
  @discardableResult
  package func finish() -> Bool {
    let (first, waiting) = state.withLock { state in
      let first = !state.ended
      state.ended = true
      defer { state.waiting.removeAll() }
      return (first, Array(state.waiting.values))
    }
    for continuation in waiting {
      continuation.resume()
    }
    return first
  }

  /// Returns once the connection has ended, or this task is cancelled.
  package func wait() async {
    let id = state.withLock { state in
      defer { state.next += 1 }
      return state.next
    }
    await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
        let now = state.withLock { state in
          guard !state.ended, !Task.isCancelled else {
            return true
          }
          state.waiting[id] = continuation
          return false
        }
        if now {
          continuation.resume()
        }
      }
    } onCancel: {
      let continuation = state.withLock { $0.waiting.removeValue(forKey: id) }
      continuation?.resume()
    }
  }
}
