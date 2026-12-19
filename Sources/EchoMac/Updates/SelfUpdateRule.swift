/// When an update installs by itself with nobody at this Mac: only on a shared Mac, so the Macs that open it aren't
/// left on an older version, and only once nobody has touched it for a while.
nonisolated enum SelfUpdateRule {
  /// How long nobody touches this Mac before an update installs with nobody at it: long enough that someone who
  /// stepped away isn't back in the moment Echo quits and reopens.
  static let untouched = Duration.seconds(10 * 60)

  /// What to do now.
  enum Answer: Equatable {
    /// Install.
    case install
    /// Ask again after this long, as only the time untouched is short.
    case after(Duration)
    /// Not by itself: ask again once something else changes.
    case no
  }

  /// Whether a downloaded update installs by itself now.
  ///
  /// - Parameters:
  ///   - sharing: Whether this Mac is shared.
  ///   - sessionsIdle: Whether no session is open, asked for or winding down, here or from here.
  ///   - verified: Whether the update is downloaded and passed every check.
  ///   - automatic: Whether the person leaves updates on by themselves.
  ///   - untouchedFor: How long since anyone last used this Mac's keyboard, mouse or trackpad.
  /// - Returns: The answer.
  static func answer(
    sharing: Bool,
    sessionsIdle: Bool,
    verified: Bool,
    automatic: Bool,
    untouchedFor: Duration
  ) -> Answer {
    guard sharing, sessionsIdle, verified, automatic else {
      return .no
    }
    return untouchedFor >= untouched ? .install : .after(untouched - untouchedFor)
  }
}
