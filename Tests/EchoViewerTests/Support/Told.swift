import Synchronization

/// What a test was told, in order, with a wait that ends as the telling it waits for comes, rather than by looking
/// again and again. A class, as its `Mutex` can't be copied.
final class Told<Value: Sendable>: Sendable {
  private struct Waiter {
    let holds: @Sendable () -> Bool
    let go: CheckedContinuation<Void, Never>
  }

  private struct State {
    var all: [Value] = []
    var waiting: [Int: Waiter] = [:]
    var next = 0
  }

  private let state = Mutex(State())

  /// Everything told so far, in order.
  var all: [Value] {
    state.withLock { $0.all }
  }

  /// The last thing told.
  var last: Value? {
    state.withLock { $0.all.last }
  }

  /// Takes one more telling, and lets go whoever waited for it.
  func record(_ value: Value) {
    let waiting = state.withLock { state in
      state.all.append(value)
      return state.waiting
    }
    for (id, waiter) in waiting where waiter.holds() {
      wake(id)
    }
  }

  /// Waits until what was told makes the condition hold; at once when it does already.
  ///
  /// - Parameter holds: The condition, asked again at each telling.
  func until(_ holds: @escaping @Sendable () -> Bool) async {
    await withCheckedContinuation { go in
      let id = state.withLock { state in
        state.next += 1
        state.waiting[state.next] = Waiter(holds: holds, go: go)
        return state.next
      }
      // It may hold already, or since the wait began.
      if holds() {
        wake(id)
      }
    }
  }

  // Each waiter goes once, however many tellings find its condition holding.
  private func wake(_ id: Int) {
    let waiter = state.withLock { $0.waiting.removeValue(forKey: id) }
    waiter?.go.resume()
  }
}
