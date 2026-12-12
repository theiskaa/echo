import EchoTestSupport
import Testing

@testable import EchoFront

extension ManualClock {
  /// The waits a session keeps on its clock once the Mac let it in, for as long as its link lasts: its next probe, its
  /// next stats and its next look for silence.
  static let sessionWaits = 3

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
