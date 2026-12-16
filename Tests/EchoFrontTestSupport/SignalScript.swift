import EchoFront

/// A device's signals as a test scripts them: each follow gives the reading as it stands, at once, then each reading
/// the test gives, until it stops; how often it was followed and stopped is counted.
@MainActor
package final class SignalScript {
  /// The reading as it stands, which a follow gives first.
  package private(set) var reading = SavingFacts()
  /// How many times the signals were followed, and how many of those stopped.
  package private(set) var follows = 0
  package private(set) var stops = 0
  private var told: AsyncStream<SavingFacts>.Continuation?

  /// A script whose reading is a cool device on battery and an unmetered network.
  package init() {}

  /// Whether something follows the signals now.
  package var isFollowed: Bool {
    follows > stops
  }

  /// The device says something new.
  ///
  /// - Parameter change: Changes the reading.
  package func say(_ change: (inout SavingFacts) -> Void) {
    change(&reading)
    told?.yield(reading)
  }

  /// The signals.
  package var signals: DeviceSignals {
    DeviceSignals { [self] in
      follows += 1
      let (readings, tell) = AsyncStream<SavingFacts>.makeStream()
      tell.onTermination = { _ in
        // Unstructured: a stream ends on no particular thread; the count is the main actor's.
        Task { @MainActor in self.stops += 1 }
      }
      told = tell
      tell.yield(reading)
      return readings
    }
  }
}
