/// Whether the screen is locked, as one notice of the lock said it, numbered in the order the notices were told, so
/// what a session read at once and what it hears after share one order: a notice older than what it read is dropped.
struct LockNotice: Sendable, Equatable {
  /// Whether the screen is locked.
  let locked: Bool
  /// Its place among the notices told, from 1; 0 before any.
  let number: UInt64

  /// Nothing told yet.
  static let none = LockNotice(locked: false, number: 0)
}
