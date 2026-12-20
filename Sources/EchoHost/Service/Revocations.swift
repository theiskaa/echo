import EchoLink
import Synchronization

/// How many times each Mac's leave to connect here was taken back: what a Mac being let in, and a Remember the person
/// chose for it, check, so neither outlasts a Forget that began since.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as the paired list's store asks it while holding the
/// list's lock, where nothing may wait.
final class Revocations: Sendable {
  private let counts = Mutex<[KeyHash: Int]>([:])

  /// None taken back yet.
  init() {}

  /// How many times the Mac's leave was taken back, as something that a Forget must outlast begins.
  ///
  /// - Parameter key: Its key's hash.
  /// - Returns: The count, for ``stands(_:since:)``.
  func count(of key: KeyHash) -> Int {
    counts.withLock { $0[key] ?? 0 }
  }

  /// A Forget of the Mac began.
  ///
  /// - Parameter key: Its key's hash.
  func revoke(_ key: KeyHash) {
    counts.withLock { $0[key, default: 0] += 1 }
  }

  /// Whether no Forget of the Mac began since `count` was read.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - count: What ``count(of:)`` said then.
  /// - Returns: Whether it stands.
  func stands(_ key: KeyHash, since count: Int) -> Bool {
    counts.withLock { ($0[key] ?? 0) == count }
  }
}
