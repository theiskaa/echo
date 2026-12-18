import EchoWire

/// A zoom out past the picture showing, with no picture of the whole display under it, held at the edge of what the
/// picture showing covers until a picture of the part it asked for shows, so the edges it opens never show empty: the
/// first of any generation of that part, from the one placed for it already or first started for it on. Whoever holds
/// it sends it on with a new session, lets it go with another display or ask, and sends it on after
/// ``Motion/zoomOutHold`` at most.
nonisolated struct SettleHold {
  /// The part of the display asked for; nil for all of it.
  let asked: Region?
  /// The first generation that may answer the ask, once known; before then, any of the part asked.
  private(set) var since: UInt32?

  /// Creates the hold for what was asked.
  ///
  /// - Parameters:
  ///   - asked: The part of the display asked for; nil for all of it.
  ///   - placed: The generation placed now and the part it shows, while its first picture is still to draw.
  init(asked: Region?, placed: (generation: UInt32, region: Region?)?) {
    self.asked = asked
    since = placed.flatMap { $0.region == asked ? $0.generation : nil }
  }

  /// A generation was placed: the first to show the part asked is the first that may answer the ask.
  ///
  /// - Parameter started: The generation.
  mutating func placed(_ started: StreamStarted) {
    if since == nil, started.region == asked {
      since = started.generation
    }
  }

  /// Whether a generation's pictures showing releases it: they show the part asked, and the generation is the first
  /// that may answer or newer.
  ///
  /// - Parameters:
  ///   - generation: The generation whose pictures show.
  ///   - region: The part of the display they show; nil for all of it.
  /// - Returns: Whether it does.
  func releases(_ generation: UInt32, showing region: Region?) -> Bool {
    region == asked && since.map { generation >= $0 } ?? true
  }
}
