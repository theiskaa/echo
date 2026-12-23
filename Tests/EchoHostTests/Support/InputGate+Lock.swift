@testable import EchoHost

extension InputGate {
  /// A gate on a Mac that told no lock yet, as a test that isn't about the lock starts from.
  ///
  /// - Parameters:
  ///   - allowed: Whether the viewer may control this Mac to begin with.
  ///   - waiting: Whether input waits until ``open()``.
  convenience init(_ allowed: Bool, waiting: Bool = false) {
    self.init(allowed, waiting: waiting, lock: .none)
  }

  /// The screen locked or unlocked, told as the newest notice.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    lock(LockNotice(locked: locked, number: lockNumber + 1))
  }
}
