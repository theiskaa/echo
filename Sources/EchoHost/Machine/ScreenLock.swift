/// How this account's screen stands: unlocked in front, locked at its own lock screen, or away, as another account is
/// in front or its session can't be read.
public enum ScreenLock: Sendable, Equatable {
  /// Unlocked, with this account in front.
  case unlocked
  /// Locked, with this account's own lock screen in front: only its password unlocks it.
  case locked
  /// Another account is in front, or this account's session can't be read.
  case away

  /// Whether what only an unlocked screen allows stays closed.
  var isLocked: Bool {
    self != .unlocked
  }

  /// The screen as a session read says it stands: away unless this account is in front.
  ///
  /// - Parameter session: This account's session as read now.
  /// - Returns: How it stands.
  static func reading(_ session: LockWatch.Session) -> ScreenLock {
    guard session.inFront else {
      return .away
    }
    return session.locked ? .locked : .unlocked
  }
}
