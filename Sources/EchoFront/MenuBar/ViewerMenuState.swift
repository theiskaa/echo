import EchoUI

/// What the View menu shows of the open visit: which items apply now, and which are on.
package struct ViewerMenuState: Equatable {
  /// Whether a picture shows, so the items apply.
  package var connected: Bool
  /// Whether control may be taken.
  package var canControl: Bool
  /// Whether the person controls the other Mac now.
  package var controlling: Bool
  /// Whether the stats show.
  package var showsStats: Bool
  /// Fit or Actual Size.
  package var scale: ViewerScale
  /// Whether Fit and Actual Size act now: on a session's picture, not on one a reconnect paused.
  package var scales = false
  /// Whether the Mac's own commands reach it now: while controlling a live picture (``InputRoute/reaches(_:)``).
  package var sends = false
}
