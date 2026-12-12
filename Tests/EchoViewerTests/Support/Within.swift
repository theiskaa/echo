/// Runs `work` while other tasks get as many turns, and gives what it returns, or nil once the turns run out first,
/// when `work` is cancelled. It counts turns, not time, as `eventually` does: a wait that never ends fails its test by
/// name at once rather than holding the whole run, and a wait that ends stops counting.
///
/// - Parameters:
///   - turns: How many times other tasks may run before it gives up.
///   - work: What is waited for; it should end once cancelled.
/// - Returns: What `work` returned, or nil when the turns ran out.
/// - Throws: What `work` throws.
func within<Value: Sendable>(
  turns: Int = 100_000,
  _ work: @escaping @Sendable () async throws -> Value
) async throws -> Value? {
  try await withThrowingTaskGroup(of: Value?.self) { group in
    group.addTask {
      try await work()
    }
    group.addTask {
      for _ in 0..<turns where !Task.isCancelled {
        await Task.yield()
      }
      return nil
    }
    defer { group.cancelAll() }
    return try await group.next() ?? nil
  }
}
