/// Runs `work`, and calls `then` once: when the work is done, or when `limit` passes, whichever comes first. For
/// waits that must end, such as quitting or reopening, whatever happens to the work.
///
/// - Parameters:
///   - work: What is waited for; it may go on past the limit.
///   - limit: The longest wait.
///   - pause: Waits for a while, or throws once cancelled; the real clock unless given.
///   - then: What comes after, called once.
func firstOf(
  _ work: @escaping @MainActor () async -> Void,
  orAfter limit: Duration,
  pause: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
  then: @escaping @MainActor () -> Void
) {
  // Unstructured: the caller moves on at once; `then` comes with the first of the two, and the work may run on
  // past it to its end.
  Task { @MainActor in
    await withTaskGroup(of: Bool.self) { group in
      group.addTask {
        await work()
        return true
      }
      group.addTask {
        try? await pause(limit)
        return false
      }
      let workDone = await group.next() ?? false
      then()
      // The timer goes once the work is done; work still running when the limit came goes on undisturbed.
      if workDone {
        group.cancelAll()
      }
    }
  }
}
