import EchoWire

/// A settle out past the picture showing, with no picture of the whole display under it, held until the first
/// picture of the generation that answers its ask draws, so the edges it opens never show empty: that generation is
/// the one whose start shows the part asked, or the one placed for it already. Nothing else releases it: neither a
/// generation placed, nor another's picture.
nonisolated struct SettleHold {
  /// The part of the display asked for; nil for all of it.
  let asked: Region?
  /// The generation that answers the ask, once known.
  private(set) var generation: UInt32?

  /// Creates the hold for what was asked.
  ///
  /// - Parameters:
  ///   - asked: The part of the display asked for; nil for all of it.
  ///   - placed: The generation placed now and the part it shows, while its first picture is still to draw.
  init(asked: Region?, placed: (generation: UInt32, region: Region?)?) {
    self.asked = asked
    generation = placed.flatMap { $0.region == asked ? $0.generation : nil }
  }

  /// A generation was placed: the first to show the part asked answers the ask.
  ///
  /// - Parameter started: The generation.
  mutating func placed(_ started: StreamStarted) {
    if generation == nil, started.region == asked {
      generation = started.generation
    }
  }

  /// Whether the first picture of `generation` drawing releases it.
  ///
  /// - Parameter generation: The generation whose first picture drew.
  /// - Returns: Whether it does.
  func releases(_ generation: UInt32) -> Bool {
    self.generation == generation
  }
}
