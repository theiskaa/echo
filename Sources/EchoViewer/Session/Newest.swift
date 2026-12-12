/// Something said to one task from anywhere, without waiting: the task takes each value in turn, and while it is
/// busy only the newest waits, so nothing piles up behind it.
struct Newest<Value: Sendable>: Sendable {
  /// What was said, the newest in place of any still waiting.
  let values: AsyncStream<Value>
  private let continuation: AsyncStream<Value>.Continuation

  /// Nothing said yet.
  init() {
    (values, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// Says a value, in place of one still waiting.
  ///
  /// - Parameter value: The value.
  func say(_ value: Value) {
    continuation.yield(value)
  }
}

extension Newest where Value == Void {
  /// Wakes the task, once however often it is asked before it runs.
  func say() {
    continuation.yield()
  }
}
