/// What `work` gives back, or nil once `limit` is up or the work fails. The loser is cancelled and waited for, so the
/// work must stop when cancelled, as a send and a wait on a stream do; one slow to stop goes through
/// ``withDeadline(_:failure:cancelled:endingOn:pause:lost:_:)``, which leaves it behind.
///
/// - Parameters:
///   - limit: How long the work is given; none begins when it is up already.
///   - pause: The clock's sleep.
///   - work: The work.
/// - Returns: Its answer, or nil.
@discardableResult
package func within<Value: Sendable>(
  _ limit: Duration,
  pause: @escaping @Sendable (Duration) async throws -> Void,
  _ work: @escaping @Sendable () async throws -> Value
) async -> Value? {
  guard limit > .zero else {
    return nil
  }
  return await withTaskGroup(of: Value?.self) { group in
    group.addTask {
      try? await work()
    }
    group.addTask {
      try? await pause(limit)
      return nil
    }
    let first = await group.next() ?? nil
    group.cancelAll()
    return first
  }
}
