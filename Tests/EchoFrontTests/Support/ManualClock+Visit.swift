import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoFront

extension ManualClock {
  /// Moves the clock past the time a visit left gives its last copy to come, once that wait and `others` beside it
  /// are all that wait on the clock. The time is short of the silence a session takes for a stall, so a session that
  /// still runs stays as it is.
  ///
  /// - Parameter others: How many wait beside the visit left.
  @MainActor
  func passLastCopy(beside others: Int) async {
    await eventually { sleeping == others + 1 }
    advance(by: LastCopyRule.copy)
  }
}
