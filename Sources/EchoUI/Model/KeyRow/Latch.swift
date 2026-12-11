/// Where a modifier on the keys row stands, as iOS's own Shift latches: one value the row draws and the modifier's
/// latch keeps, so the two never drift.
public enum Latch: Equatable, Sendable {
  /// Up.
  case off
  /// Down for the next key, click or scroll, then up.
  case once
  /// Down until it is tapped again.
  case locked
  /// Down while a finger holds its key, and up at the lift unless it was latched before.
  case held
}
