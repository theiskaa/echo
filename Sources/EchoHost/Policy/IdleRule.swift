import EchoLink

/// When sharing is idle enough to close for an update without ending anything a Mac is doing or about to do again:
/// no session runs or is being let in, no request waits, nothing is held for a viewer to take up, the last session
/// ended long enough ago that its viewer has stopped trying to come back (``ComeBack``), and no Mac the person stopped
/// is still to be told so as it tries again (``HostService/stopHolds``).
enum IdleRule {
  /// When to ask again while a Mac is being let in or a transfer is held, which shows nowhere the app can watch: a
  /// Mac let in becomes a session, or is turned away, within the few seconds admission takes.
  static let busyRetry = Duration.seconds(5)

  /// Whether sharing may close now, and if not, when to ask again.
  ///
  /// - Parameters:
  ///   - busy: Whether a session runs or is being let in, or a request waits.
  ///   - holding: Whether a transfer is held, or under way, for any Mac.
  ///   - lastEnded: When the last session ended, on the service's clock; nil if none has.
  ///   - stopsEnd: When the last Stop still turning a Mac away stops doing so, on the same clock; nil if none does.
  ///   - now: The time now, on the same clock.
  /// - Returns: The answer.
  static func answer(
    busy: Bool,
    holding: Bool,
    lastEnded: Duration?,
    stopsEnd: Duration?,
    now: Duration
  ) -> IdleAnswer {
    guard !busy, !holding else {
      return .retry(after: busyRetry)
    }
    // The last moment something could still come back, or be told it was stopped.
    let quietFrom = [lastEnded.map { $0 + ComeBack.within }, stopsEnd]
      .compactMap { $0 }
      .max()
    if let quietFrom, now < quietFrom {
      return .retry(after: quietFrom - now)
    }
    return .closed
  }
}
