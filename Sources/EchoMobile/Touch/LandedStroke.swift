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

  /// Every finger lifted: the next to land decides afresh.
  mutating func lifted() {
    down = false
  }
}
