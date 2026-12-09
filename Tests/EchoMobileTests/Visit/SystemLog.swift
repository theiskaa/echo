import EchoTestSupport

@testable import EchoMobile

/// A stage's system for tests: what the stage asked of it, in order, and each time it took, to run out by hand.
@MainActor
final class SystemLog {
  /// "begin" and "end" as time is taken and let go; whether the screen stays lit is not written.
  let log = Recorder<String>()
  /// What each time taken calls as it runs out.
  let ranOut = Recorder<@MainActor @Sendable () -> Void>()

  /// The system.
  var system: StageSystem {
    StageSystem(
      keepsScreenLit: { _ in },
      beginTime: { [log, ranOut] in
        ranOut.record($0)
        log.record("begin")
        return log.all.count
      },
      endTime: { [log] _ in log.record("end") }
    )
  }
}
