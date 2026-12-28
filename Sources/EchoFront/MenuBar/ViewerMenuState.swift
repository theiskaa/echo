import EchoModel
import EchoViewer

/// What the View menu shows of the open visit: which items apply now, and which are on.
package struct ViewerMenuState: Equatable {
  /// Whether a picture shows, so the items apply.
  package var connected: Bool
  /// Whether control may be taken.
  package var canControl: Bool
  /// Whether the Mac lets this device control it, as it last said, a pause of the picture aside.
  package var leave = ControlLeave.allowed
  /// Whether the person controls the other Mac now.
  package var controlling: Bool
  /// Whether the stats show.
  package var showsStats: Bool
  /// Fit or Actual Size.
  package var scale: ViewerScale
  /// Where the front end's own zoom stands: between Fit and Actual Size neither is ticked, and Zoom In and Zoom Out go
  /// only where they zoom.
  package var zoom = ZoomStanding.fit
  /// Whether Fit and Actual Size act now: on a session's picture, not on one a reconnect paused.
  package var scales = false
  /// Whether the Mac's own commands reach it now: while controlling a live picture (``InputRoute/reaches(_:)``).
  package var sends = false
  /// What the speaker over the picture does when pressed, which the sound item does too: hears the other Mac (true) or
  /// mutes it (false); nil while no speaker shows.
  package var soundHears: Bool?
  /// The sound item's title, in the other Mac's name: "Hear Studio", or "Mute Studio" once asked; nil while no speaker
  /// shows.
  package var soundTitle: String?
}
