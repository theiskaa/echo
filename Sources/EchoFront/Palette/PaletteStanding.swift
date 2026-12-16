/// Where the open visit stands, as the command palette tells which of its rows run now and why the others can't.
package enum PaletteStanding: Equatable, Sendable {
  /// Reaching the Mac, or waiting for it to let this device in.
  case opening
  /// Watching a Mac that may be controlled.
  case watching
  /// Controlling it.
  case controlling
  /// The Mac is locked.
  case locked
  /// The person there let this device watch only.
  case watchOnly
  /// Not until Accessibility is on for Echo there.
  case needsAccessibility
  /// The link dropped; trying again.
  case reconnecting
}
