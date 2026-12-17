import Observation

/// Returns once `condition` holds, reading it again only when something it read changes, or once the caller is
/// cancelled: how an app's work waits on its observable state.
///
/// - Parameter condition: Reads the observable state.
func until(_ condition: @escaping @MainActor () -> Bool) async {
  while !Task.isCancelled {
    let (changes, changed) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    guard !withObservationTracking(condition, onChange: { changed.yield() }) else {
      return
    }
    for await _ in changes {
      break
    }
  }
}

/// Returns once `condition` holds or `wait` passes, whichever comes first, and calls the other off.
///
/// - Parameters:
///   - condition: What is waited for, read again on each change to what it observes.
///   - wait: The longest wait.
///   - pause: Waits for a while, or throws once cancelled.
func until(
  _ condition: @escaping @MainActor () -> Bool,
  orAfter wait: Duration,
  pause: @escaping @MainActor (Duration) async throws -> Void
) async {
  await withTaskGroup(of: Void.self) { group in
    group.addTask {
      await until(condition)
    }
    group.addTask {
      try? await pause(wait)
    }
    await group.next()
    group.cancelAll()
  }
}
