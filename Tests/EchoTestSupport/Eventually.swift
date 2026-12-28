import Testing

/// Waits for `condition` by letting other tasks run, and records an issue instead of hanging when it never holds, or
/// as the test is cancelled, as at its time limit. It counts turns, not time, which is a fair limit only for work on
/// Swift's own threads: what the decoder, the GPU or the network does can take longer than any count of turns. Each
/// turn asks the condition again, so a wait on observable state is cheaper by ``untilObserved(sourceLocation:_:)``.
///
/// - Parameters:
///   - turns: How many times other tasks may run before giving up.
///   - condition: What to wait for.
///   - sourceLocation: Where the wait is, for the issue.
public func eventually(
  turns: Int = 100_000,
  _ condition: () async -> Bool,
  sourceLocation: SourceLocation = #_sourceLocation
) async {
  for _ in 0..<turns {
    guard !Task.isCancelled else {
      break
    }
    if await condition() {
      return
    }
    await Task.yield()
  }
  Issue.record("the condition never held", sourceLocation: sourceLocation)
}

/// Lets what was started run as far as it goes, by letting other tasks run. It counts turns, not time.
///
/// - Parameter turns: How many times other tasks may run.
public func settle(turns: Int = 1_000) async {
  for _ in 0..<turns {
    await Task.yield()
  }
}
