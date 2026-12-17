/// The transfers one way a session's viewer opens, taken one at a time in the order they came, and a way to hear that
/// another came without taking it: a resume still waiting for what is held gives way to the transfer after it, so one
/// the viewer gave up for a newer holds that one up no longer than it takes to stop waiting.
actor OpeningLine<Item: Sendable> {
  private var items: [Item] = []
  private var ended = false
  // Those waiting for a change, by a number each.
  private var waiting: [Int: AsyncStream<Void>.Continuation] = [:]
  private var waits = 0

  /// Takes in each opening as it comes, until they end or the task is cancelled. Runs beside the one taking them.
  ///
  /// - Parameter openings: The openings, as they come.
  func feed(from openings: AsyncStream<Item>) async {
    for await item in openings {
      items.append(item)
      changed()
    }
    ended = true
    changed()
  }

  /// The next opening, waited for.
  ///
  /// - Returns: The opening; nil once they ended and each was taken, or the task was cancelled.
  func next() async -> Item? {
    while items.isEmpty, !ended, !Task.isCancelled {
      await change()
    }
    return items.isEmpty ? nil : items.removeFirst()
  }

  /// Runs `work` until it returns, cancelling it once another opening waits, or none can come, so it stops waiting.
  ///
  /// - Parameter work: What runs; once cancelled it returns as soon as it can, having taken nothing it can't keep.
  /// - Returns: What `work` returned.
  nonisolated func untilAnother<Value: Sendable>(_ work: @escaping @Sendable () async -> Value) async -> Value {
    // Unstructured: the work, cancelled as another opening waits or as the caller is.
    let working = Task {
      await work()
    }
    // Unstructured: the watch for another opening, cancelled once the work returned.
    let watching = Task {
      await self.another()
      working.cancel()
    }
    let value = await withTaskCancellationHandler {
      await working.value
    } onCancel: {
      working.cancel()
    }
    watching.cancel()
    return value
  }

  // Returns once another opening waits, none can come, or the task is cancelled.
  private func another() async {
    while items.isEmpty, !ended, !Task.isCancelled {
      await change()
    }
  }

  // Returns at the next change, or once the task is cancelled.
  private func change() async {
    let (changes, change) = AsyncStream<Void>.makeStream()
    waits += 1
    let wait = waits
    waiting[wait] = change
    for await _ in changes {
      break
    }
    waiting[wait] = nil
  }

  private func changed() {
    for waiter in waiting.values {
      waiter.yield()
    }
  }
}
