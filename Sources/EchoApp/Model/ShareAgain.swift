/// When sharing that couldn't listen is tried again while the person's choice is on: soon, as a copy of Echo quitting
/// may hold the port a while yet, then less often, as a network may take a long time to come back.
enum ShareAgain {
  private static let waits: [Duration] = [.seconds(5), .seconds(30), .seconds(300)]

  /// The wait before the next try.
  ///
  /// - Parameter tries: How many tries came before.
  /// - Returns: The wait: five seconds, then thirty, then five minutes each time.
  static func wait(after tries: Int) -> Duration {
    waits[min(max(tries, 0), waits.count - 1)]
  }
}
