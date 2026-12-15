import Synchronization
import Testing

/// What a test was told, in order, with a wait that ends as the telling it waits for comes, rather than by looking
/// again and again. A class, as its `Mutex` can't be copied.
public final class Told<Value: Sendable>: Sendable {
  private struct Waiter {
    let holds: @Sendable () -> Bool
    let go: CheckedContinuation<Bool, Never>
  }

  private struct State {
    var all: [Value] = []
    var waiting: [Int: Waiter] = [:]
    var next = 0
  }

  private let state = Mutex(State())

  /// Nothing told yet.
  public init() {}

  /// Everything told so far, in order.
  public var all: [Value] {
    state.withLock { $0.all }
  }

  /// The last thing told.
  public var last: Value? {
    state.withLock { $0.all.last }
  }

  /// Takes one more telling, and lets go whoever waited for it.
  public func record(_ value: Value) {
    let waiting = state.withLock { state in
      state.all.append(value)
      return state.waiting
    }
    for (id, waiter) in waiting where waiter.holds() {
      wake(id, held: true)
    }
  }

  /// Waits until what was told makes the condition hold; at once when it does already. It takes no turns while it
  /// waits: one that never comes holds its test until the suite's time limit cancels it, which ends the wait and fails
  /// the test where it waited.
  ///
  /// - Parameters:
  ///   - sourceLocation: Where the test waited.
  ///   - holds: The condition, asked again at each telling.
  public func until(
    sourceLocation: SourceLocation = #_sourceLocation,
    _ holds: @escaping @Sendable () -> Bool
  ) async {
    let held = await waited(for: holds)
    if !held, !holds() {
      Issue.record("what the test waited for was never told", sourceLocation: sourceLocation)
    }
  }

  // Whether the condition came to hold: false once the wait is cancelled.
  private func waited(for holds: @escaping @Sendable () -> Bool) async -> Bool {
    let id = state.withLock { state in
      state.next += 1
      return state.next
    }
    return await withTaskCancellationHandler {
      await withCheckedContinuation { go in
        let cancelled = state.withLock { state in
          guard !Task.isCancelled else {
            return true
          }
          state.waiting[id] = Waiter(holds: holds, go: go)
          return false
        }
        if cancelled {
          go.resume(returning: false)
        } else if holds() {
          // It may hold already, or since the wait began.
          wake(id, held: true)
        }
      }
    } onCancel: {
      wake(id, held: false)
    }
  }

  // Each waiter goes once, however many tellings find its condition holding.
  private func wake(_ id: Int, held: Bool) {
    let waiter = state.withLock { $0.waiting.removeValue(forKey: id) }
    waiter?.go.resume(returning: held)
  }
}
