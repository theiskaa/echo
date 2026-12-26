/// What the menu bar glyph says at a glance.
enum GlyphState: Equatable {
  /// Running, not shared.
  case idle
  /// Approved Macs can open this one.
  case sharing
  /// Another Mac is open here, watched or controlled: drawn as in use.
  case visiting
  /// Someone is watching or controlling this Mac: a capsule in the status colour.
  case inUse
  /// The Mac using this one hears its sound too, by its name: drawn as in use, and said so.
  case hearing(String)
  /// Opening another Mac, or a Mac is asking: the ring breathes.
  case connecting
  /// The person chose to share this Mac but it isn't shared, as sharing couldn't start: the sharing mark, dim.
  case notShared
}
