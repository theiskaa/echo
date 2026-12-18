import EchoTestSupport
import Observation
import Testing

/// Waits on observable state: each change to what a condition reads asks it again, so a test waits for the change it
/// needs rather than looking again and again.
enum Observed {
  /// Waits until `holds` does: at once when it does already. A change that never comes holds the test until its time
  /// limit cancels it, which fails the test where it waited.
  ///
  /// - Parameters:
  ///   - sourceLocation: Where the test waited.
  ///   - holds: The condition, over observable state.
  @MainActor
  static func until(sourceLocation: SourceLocation = #_sourceLocation, _ holds: @escaping @MainActor () -> Bool) async {
    while !holds(), !Task.isCancelled {
      let changed = Told<Void>()
      withObservationTracking {
        _ = holds()
      } onChange: {
        changed.record(())
      }
      await changed.until(sourceLocation: sourceLocation) { !changed.all.isEmpty }
    }
  }
}
