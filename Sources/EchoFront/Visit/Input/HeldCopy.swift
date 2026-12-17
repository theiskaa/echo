/// Files or a picture read on this device for one ⌘V, as the person pasted: what the ⌘V sends, once their app handed
/// them over. Dropped unsent, what was kept for them goes.
package struct HeldCopy: Sendable {
  /// The number its clipboard read it by, which a ⌘V dropped before it went gives back (``ClipboardSeam/again``).
  package let number: Int
  /// Waits for the copy, as its app hands it over: what the ⌘V sends, or why nothing goes.
  package let take: @MainActor @Sendable () async -> PasteCopy

  /// Creates a ⌘V's own copy.
  ///
  /// - Parameters:
  ///   - number: The number its clipboard read it by; 0 where nothing goes again.
  ///   - take: Waits for the copy.
  package init(number: Int = 0, take: @escaping @MainActor @Sendable () async -> PasteCopy) {
    self.number = number
    self.take = take
  }
}
