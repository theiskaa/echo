import Testing

extension ManualClock {
  // Short of the silence a session takes for a stall, many times over.
  private static let step = Duration.milliseconds(100)

  /// Moves the clock on by `time` a step at a time, each step only once `waits` wait on the clock again: a session
  /// whose Mac answers its probes hears one between any two steps, so however long the time, it hears no silence.
  ///
  /// - Parameters:
  ///   - time: How far to move the clock.
  ///   - waits: How many wait on the clock between steps.
  ///   - sourceLocation: Where the wait is, for the issue when the waits never come back.
  public func pass(_ time: Duration, while waits: Int, sourceLocation: SourceLocation = #_sourceLocation) async {
    var left = time
    while left > .zero {
      await eventually({ sleeping == waits }, sourceLocation: sourceLocation)
      let step = min(left, Self.step)
      advance(by: step)
      left -= step
    }
  }
}
