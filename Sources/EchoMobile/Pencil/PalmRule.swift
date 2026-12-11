/// A hand resting on the glass while the Pencil works: a finger that lands while a Pencil touch is down is the palm's,
/// and no finger's gesture takes it; once the Pencil lifts, fingers are taken again. iPadOS rejects most palms by
/// itself; this is for what it lets through. Pure.
nonisolated struct PalmRule {
  private var pencilDown = false

  /// Whether a finger landing now is taken by the fingers' gestures.
  var takesFinger: Bool {
    !pencilDown
  }

  /// The Pencil's tip touched the glass, or lifted from it.
  ///
  /// - Parameter down: Whether it is down now.
  mutating func pencil(down: Bool) {
    pencilDown = down
  }
}
