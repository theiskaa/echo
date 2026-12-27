/// What each while (``Motion/dragSilence``) without a word of a dragged key means, before iOS 27, where a key let go
/// where it does nothing tells nobody: that it was let go, and after another, that its place may fill. Pure.
struct DragSilence {
  /// What a while that passed leaves to do.
  enum Step {
    /// Nothing: a word of the key came meanwhile.
    case stillDragged
    /// The key counts as let go, and the others come to rest.
    case letsGo
    /// The key shows in its place again.
    case shows
  }

  // How many words had come as the last while ended.
  private var heard: Int

  /// Creates it as a drag begins.
  ///
  /// - Parameter heard: How many words of a dragged key have come so far.
  init(heard: Int) {
    self.heard = heard
  }

  /// A while passed.
  ///
  /// - Parameters:
  ///   - count: How many words of a dragged key have come by now.
  ///   - isHeld: Whether the finger still counts as holding the key.
  /// - Returns: What to do.
  mutating func lasted(heard count: Int, isHeld: Bool) -> Step {
    guard count == heard else {
      heard = count
      return .stillDragged
    }
    return isHeld ? .letsGo : .shows
  }
}
