import EchoFront
import EchoLink

nonisolated extension VisitShown {
  /// Whether going back to the home leaves this visit: once it ended, its page having said how, but for one nothing
  /// answered, as the home says what to check on its Mac; and from its own page while its Mac hasn't let this device in
  /// and no row lists that Mac, as after a name typed, since nothing on the home would say it is still asking.
  ///
  /// - Parameters:
  ///   - inSight: Whether its page is the one gone back from.
  ///   - macs: The Macs listed.
  /// - Returns: Whether Back leaves it.
  func leavesWithBack(inSight: Bool, in macs: [ListedMac]) -> Bool {
    if ended, !unanswered {
      return true
    }
    return inSight && !letIn && listed(in: macs) == nil
  }
}
