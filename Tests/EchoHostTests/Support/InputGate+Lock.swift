@testable import EchoHost

extension InputGate {
  /// The screen locked or unlocked, told as the newest notice.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    lock(LockNotice(locked: locked, number: lockNumber + 1))
  }
}
