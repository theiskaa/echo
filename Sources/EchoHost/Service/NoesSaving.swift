import EchoLink

/// The person's noes to one thing a paired Mac may do here that are still being saved, counted for each Mac: until the
/// last is saved it holds, whatever the list says of that Mac.
struct NoesSaving {
  private var counts: [KeyHash: Int] = [:]

  /// Whether a no for a Mac is still being saved.
  ///
  /// - Parameter key: Its key's hash.
  /// - Returns: Whether one is.
  func holds(_ key: KeyHash) -> Bool {
    counts[key] != nil
  }

  /// The person said no, and it is to be saved.
  ///
  /// - Parameter key: The Mac's key's hash.
  mutating func begin(_ key: KeyHash) {
    counts[key, default: 0] += 1
  }

  /// A no was saved, or couldn't be; one never begun here ends nothing.
  ///
  /// - Parameter key: The Mac's key's hash.
  mutating func end(_ key: KeyHash) {
    let left = (counts[key] ?? 0) - 1
    counts[key] = left > 0 ? left : nil
  }
}
