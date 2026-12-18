import Synchronization

/// One observation wait's continuation, resumed once by whichever comes first, a change or the test's cancellation. A
/// class, as its `Mutex` can't be copied.
final class ObservationWake: Sendable {
  private struct State {
    var go: CheckedContinuation<Bool, Never>?
    var told: Bool?
  }

  private let state = Mutex(State())

  /// Keeps the continuation, resuming it at once if the wait was told already, as when cancelled before it began.
  func hold(_ go: CheckedContinuation<Bool, Never>) {
    let told = state.withLock { state in
      guard let told = state.told else {
        state.go = go
        return Bool?.none
      }
      return told
    }
    if let told {
      go.resume(returning: told)
    }
  }

  /// Resumes the wait the first time only.
  func go(_ value: Bool) {
    let go = state.withLock { state -> CheckedContinuation<Bool, Never>? in
      guard state.told == nil else {
        return nil
      }
      state.told = value
      defer { state.go = nil }
      return state.go
    }
    go?.resume(returning: value)
  }
}
