/// Whether the person has learned the trackpad, so its first-use card goes for good: once a finger moved the pointer
/// and a tap clicked while the room was a trackpad and its card had stood there long enough to be read. Moving and
/// tapping is the first thing anyone does on taking control, so the moves and taps of the card's first seconds don't
/// count: they put the card away before it could be read. Leaving the trackpad starts it over. Pure.
nonisolated struct TrackpadLearning: Equatable {
  /// How long the card stands before using the trackpad puts it away: about the time to read its title and its twenty
  /// words, unhurried. Unmeasured.
  static let reading = Duration.seconds(5)

  /// Whether the person has learned the trackpad.
  private(set) var learned = false
  // When the room last became a trackpad, while it is one, and what of it was used since the card was read.
  private var since: Duration?
  private var moved = false
  private var tapped = false

  /// The room is a trackpad now, or isn't.
  ///
  /// - Parameters:
  ///   - isTrackpad: Whether it is.
  ///   - time: When.
  mutating func room(isTrackpad: Bool, at time: Duration) {
    guard isTrackpad else {
      since = nil
      moved = false
      tapped = false
      return
    }
    since = since ?? time
  }

  /// The person used the trackpad: a finger moved the pointer, or a tap clicked.
  ///
  /// - Parameters:
  ///   - moved: Whether a finger moved the pointer.
  ///   - tapped: Whether a tap clicked.
  ///   - time: When.
  mutating func used(moved: Bool = false, tapped: Bool = false, at time: Duration) {
    guard !learned, let since, time - since >= Self.reading else {
      return
    }
    self.moved = self.moved || moved
    self.tapped = self.tapped || tapped
    learned = self.moved && self.tapped
  }
}
