import Observation
import Testing

/// Waits until `condition` holds, looking again only as a value it reads changes: never by turns or time. It reads
/// only what Observation tracks, as an `@Observable` owner's properties; a condition on anything else is never asked
/// again. One that never comes holds its test until the suite's time limit cancels it, which ends the wait and fails
/// the test where it waited.
///
/// - Parameters:
///   - sourceLocation: Where the test waited.
///   - condition: What to wait for, asked at once and again at each change to what it read.
@MainActor
public func untilObserved(
  sourceLocation: SourceLocation = #_sourceLocation,
  _ condition: @MainActor () -> Bool
) async {
  while !condition() {
    guard await changed(condition) else {
      Issue.record("what the test waited for never came", sourceLocation: sourceLocation)
      return
    }
  }
}

// Whether something the condition reads changed: false once the wait is cancelled. A change made in the same turn as
// the look can't be missed, as both are on the main actor.
@MainActor
private func changed(_ condition: @MainActor () -> Bool) async -> Bool {
  let wake = ObservationWake()
  return await withTaskCancellationHandler {
    await withCheckedContinuation { (go: CheckedContinuation<Bool, Never>) in
      wake.hold(go)
      withObservationTracking {
        _ = condition()
      } onChange: {
        wake.go(true)
      }
    }
  } onCancel: {
    wake.go(false)
  }
}
