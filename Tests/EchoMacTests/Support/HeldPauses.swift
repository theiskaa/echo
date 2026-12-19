import Synchronization

/// The waits a controller asks for, each held until the test ends it or its task is cancelled. A test hears of each
/// wait once it is held, so it waits on a wait being asked for and never on the clock.
final class HeldPauses: Sendable {
  private struct Held {
    let duration: Duration
    let wake: CheckedContinuation<Void, any Error>
  }

  private let held = Mutex<(next: Int, waits: [Int: Held])>((0, [:]))
  private let asked: AsyncStream<Duration>
  private let tell: AsyncStream<Duration>.Continuation

  /// No wait held.
  init() {
    (asked, tell) = AsyncStream.makeStream()
  }

  /// Waits until the test ends this wait, or throws once its task is cancelled.
  ///
  /// - Parameter duration: How long the controller means to wait.
  /// - Throws: `CancellationError` once the task is cancelled.
  func pause(_ duration: Duration) async throws {
    let id = held.withLock { state in
      defer { state.next += 1 }
      return state.next
    }
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (wake: CheckedContinuation<Void, any Error>) in
        let isHeld = held.withLock { state in
          guard !Task.isCancelled else {
            return false
          }
          state.waits[id] = Held(duration: duration, wake: wake)
          return true
        }
        if isHeld {
          tell.yield(duration)
        } else {
          wake.resume(throwing: CancellationError())
        }
      }
    } onCancel: {
      let wait = held.withLock { $0.waits.removeValue(forKey: id) }
      wait?.wake.resume(throwing: CancellationError())
    }
  }

  /// Waits until a wait of `duration` is asked for and held. Other waits asked for meanwhile stay held, unheard.
  ///
  /// - Parameter duration: The wait to hear of.
  func asked(for duration: Duration) async {
    for await next in asked where next == duration {
      return
    }
  }

  /// Ends every held wait of `duration`, as its time passing does.
  ///
  /// - Parameter duration: The waits to end.
  func end(_ duration: Duration) {
    let due = held.withLock { state in
      let due = state.waits.filter { $0.value.duration == duration }
      for id in due.keys {
        state.waits.removeValue(forKey: id)
      }
      return due.values.map(\.wake)
    }
    for wake in due {
      wake.resume()
    }
  }

  /// Ends every held wait as cancelling its task does, so nothing a test leaves waiting outlives it.
  func cancelAll() {
    let waits = held.withLock { state in
      defer { state.waits = [:] }
      return state.waits.values.map(\.wake)
    }
    for wake in waits {
      wake.resume(throwing: CancellationError())
    }
  }

  /// How many waits of `duration` are held now.
  ///
  /// - Parameter duration: The waits to count.
  /// - Returns: Their number.
  func holding(_ duration: Duration) -> Int {
    held.withLock { state in state.waits.values.count { $0.duration == duration } }
  }
}
