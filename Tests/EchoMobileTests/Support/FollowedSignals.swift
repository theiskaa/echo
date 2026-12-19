import EchoFront
import EchoTestSupport

/// A device's signals that tell each follow, `true`, as it starts, and each reader that stops, `false`, as it does,
/// so a test waits for a stop rather than looking again and again. Each follow gives a cool device's reading at once.
struct FollowedSignals {
  /// Each follow and each stop, in order.
  let told = Told<Bool>()

  /// The signals.
  var signals: DeviceSignals {
    DeviceSignals { [told] in
      told.record(true)
      return AsyncStream { readings in
        readings.yield(SavingFacts())
        readings.onTermination = { _ in told.record(false) }
      }
    }
  }
}
