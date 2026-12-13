import EchoWire

/// What one finger's stroke does, decided as the first finger lands and kept until every finger has lifted: a pad that
/// shows or goes as a keyboard rises, the picture zooms or the phone turns, mid-stroke never changes it. Fingers that
/// land beside the first don't decide again, and the stroke stays as it was after the lift, for a tap told then. Pure.
nonisolated struct LandedStroke {
  /// What the stroke under way does, or the last one did.
  private(set) var stroke = FingerStroke.pointer(Click.primary)
  // Whether a finger is down, so that one landing beside it keeps the stroke.
  private var down = false

  /// A finger landed: the first decides what its stroke does.
  ///
  /// - Parameter decided: What a stroke that lands there does, asked only of the first finger.
  mutating func landed(_ decided: @autoclosure () -> FingerStroke) {
    guard !down else {
      return
    }
    down = true
    stroke = decided()
  }

  /// Whether one finger's touch and hold may begin, which presses and drags: in a trackpad room everywhere but the
  /// pad's strip, whose stroke scrolls, so a finger resting there before it scrolls never grabs what is under the
  /// pointer; and everywhere where the room is no trackpad.
  ///
  /// - Parameter trackpad: Whether the room is a trackpad.
  /// - Returns: Whether it may.
  func holds(trackpad: Bool) -> Bool {
    !trackpad || stroke != .scroll
  }

  /// Every finger lifted: the next to land decides afresh.
  mutating func lifted() {
    down = false
  }
}
