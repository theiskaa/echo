import EchoHost

/// When sharing that couldn't listen is tried again while the person's choice is on: never before a Stop made in the
/// sharing that failed has run its time, as the new sharing knows nothing of it, then every five minutes, as a network
/// may take a long time to come back.
enum ShareAgain {
  private static let waits: [Duration] = [HostService.stopHolds, .seconds(300)]

  /// The wait before the next try.
  ///
  /// - Parameter tries: How many tries came before.
  /// - Returns: The wait: as long as a Stop holds, then five minutes each time.
  static func wait(after tries: Int) -> Duration {
    waits[min(max(tries, 0), waits.count - 1)]
  }
}
