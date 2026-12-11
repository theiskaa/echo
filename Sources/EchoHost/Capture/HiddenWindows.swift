import Synchronization

/// The windows of this app that the shared Mac's picture leaves out: those showing another Mac's screen, so a viewer
/// never sees a third Mac through this one, and the picture never shows itself. Echo's other windows, the banner and
/// the prompt, are in the picture, so the viewer sees why its clicks there don't land.
public final class HiddenWindows: Sendable {
  private struct State {
    var numbers: Set<UInt32> = []
    var watchers: [UInt64: @Sendable () -> Void] = [:]
    // What each picture whose stream runs or starts leaves out now, by its watcher's token.
    var leftOut: [UInt64: Set<UInt32>] = [:]
    var waiting: [UInt64: (number: UInt32, wake: CheckedContinuation<Void, Never>)] = [:]
    var next: UInt64 = 0

    // Those waiting on a window every picture now leaves out, taken off the list.
    mutating func answered() -> [CheckedContinuation<Void, Never>] {
      let answered = waiting.filter { waiter in leftOut.values.allSatisfy { $0.contains(waiter.value.number) } }
      for id in answered.keys {
        waiting[id] = nil
      }
      return answered.values.map(\.wake)
    }
  }

  private let state = Mutex(State())

  /// Creates an empty set.
  public init() {}

  /// Leaves a window out of the picture from now on.
  ///
  /// - Parameter number: Its window number.
  public func hide(_ number: Int) {
    change { $0.insert(UInt32(truncatingIfNeeded: number)).inserted }
  }

  /// Stops leaving a window out, as it closes.
  ///
  /// - Parameter number: Its window number.
  public func unhide(_ number: Int) {
    change { $0.remove(UInt32(truncatingIfNeeded: number)) != nil }
  }

  /// Waits until every picture running has left a window out, so what is drawn in it from then on reaches no viewer;
  /// returns at once when no picture runs, and when the task waiting is cancelled. A picture that starts later
  /// leaves out every window in the set before its first frame goes.
  ///
  /// The window must be left out with ``hide(_:)`` first. A window the capture can't find is never left out, so the
  /// wait for it lasts until every picture running stops.
  ///
  /// - Parameter number: Its window number.
  public func whenLeftOut(_ number: Int) async {
    let number = UInt32(truncatingIfNeeded: number)
    let id = state.withLock { state in
      state.next += 1
      return state.next
    }
    await withTaskCancellationHandler {
      await withCheckedContinuation { wake in
        let wakes = state.withLock { state -> [CheckedContinuation<Void, Never>] in
          guard !Task.isCancelled else {
            return [wake]
          }
          state.waiting[id] = (number, wake)
          return state.answered()
        }
        for wake in wakes {
          wake.resume()
        }
      }
    } onCancel: {
      let waiter = state.withLock { $0.waiting.removeValue(forKey: id) }
      waiter?.wake.resume()
    }
  }

  /// How many wait on a window now.
  var waiting: Int {
    state.withLock { $0.waiting.count }
  }

  /// What a picture leaves out now, said by the picture as its stream takes each set: the windows the capture found
  /// among those asked for, not the ones asked for. Nil once none of its streams runs or starts, so nothing of it
  /// can go.
  ///
  /// - Parameters:
  ///   - numbers: The windows its stream leaves out.
  ///   - token: What ``watch(_:)`` returned to the picture.
  func left(out numbers: Set<UInt32>?, by token: UInt64) {
    let wakes = state.withLock { state in
      state.leftOut[token] = numbers
      return state.answered()
    }
    for wake in wakes {
      wake.resume()
    }
  }

  /// The windows left out now.
  var numbers: Set<UInt32> {
    state.withLock { $0.numbers }
  }

  /// Calls `changed` whenever the set changes, until ``unwatch(_:)``.
  ///
  /// - Parameter changed: Called on no particular thread.
  /// - Returns: What ``unwatch(_:)`` takes.
  func watch(_ changed: @escaping @Sendable () -> Void) -> UInt64 {
    state.withLock { state in
      state.next += 1
      state.watchers[state.next] = changed
      return state.next
    }
  }

  /// Stops calling a watcher.
  ///
  /// - Parameter token: What ``watch(_:)`` returned.
  func unwatch(_ token: UInt64) {
    state.withLock { $0.watchers[token] = nil }
    left(out: nil, by: token)
  }

  // Watchers hear of a real change only: a window shown again, already left out, costs the picture nothing.
  private func change(_ apply: (inout Set<UInt32>) -> Bool) {
    let watchers = state.withLock { state in
      apply(&state.numbers) ? Array(state.watchers.values) : []
    }
    for changed in watchers {
      changed()
    }
  }
}
