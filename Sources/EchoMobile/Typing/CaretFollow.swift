/// When the view follows the caret: only while the person types, Echo's keyboard up or a key typed in the last
/// ``typingWindow``, so a caret moving by itself moves nothing; and the person's own hand on the view, a pinch, a pan
/// or a glide, pauses it until the next character, Delete, Return or arrow they type. Pure.
nonisolated struct CaretFollow: Equatable {
  /// How long after a key typed the caret is followed without Echo's keyboard up, as with a hardware keyboard.
  static let typingWindow = Duration.seconds(2)

  /// Whether the person's hand paused it.
  private(set) var paused = false
  /// When the person last typed; nil before any.
  private(set) var typed: Duration?

  /// The person typed a key at `now`: following goes on.
  ///
  /// - Parameter now: When.
  mutating func typed(at now: Duration) {
    typed = now
    paused = false
  }

  /// The person moved the view by hand: following pauses until they type.
  mutating func handMoved() {
    paused = true
  }

  /// Whether the caret is followed at `now`.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - keyboardUp: Whether Echo's keyboard is up.
  /// - Returns: Whether it is.
  func follows(at now: Duration, keyboardUp: Bool) -> Bool {
    guard !paused else {
      return false
    }
    return keyboardUp || typed.map { now - $0 < Self.typingWindow } ?? false
  }
}
