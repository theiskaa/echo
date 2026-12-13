import CoreGraphics
import EchoUI
import EchoWire

/// What the stage that shows a pane does for it (``StagePane``), written into the pane as one value as the stage is
/// made. With no stage nothing is placed, a still spans nothing, and a zoom asked is the pane's to take.
struct ShowingStage {
  /// Stands the layer over the part the pictures drawn now show, at once.
  var placed: () -> Void = {}
  /// Stands a still of the picture drawn until now where it showed, if there is one, the part of the display it shows
  /// given, and hides the layer behind it until the new generation's pictures take its place: how many of the
  /// screen's pixels across the still spans at the zoom shown.
  var standStill: (CGImage?, Region?) -> CGFloat = { _, _ in .zero }
  /// The new generation's pictures take the still's place: the layer comes back over it.
  var firstDrawn: () -> Void = {}
  /// Lets go of every still, as the display or the visit they were of goes.
  var stillsGone: () -> Void = {}
  /// Another display shows: whatever moves the view stops, and the stage lays out afresh about the middle kept for the
  /// new display, even at the same size and zoom. Says whether it lays out, so the size it ends at is the one told.
  var switched: () -> Bool = { false }
  /// Zooms the picture to a zoom on the settle spring, with a middle, as shares of the display, in the middle of what
  /// shows where one is given, as what zooms it says for the zoom hint, saying what it did (``StageZoomAnswer``).
  var zoom: (StageZoom, CGPoint?, ZoomHint.Mover) -> StageZoomAnswer = { _, _, _ in .noStage }
  /// Told as a finger panning the picture has rested for ``Motion/fingerRest``.
  var rested: () -> Void = {}
  /// Moves the view the least that keeps the caret, as shares of the display, in sight.
  var followCaret: (CGRect) -> Void = { _ in }
  /// Receives the Mac's pointer's shape as it changes.
  var shapes: (PointerShape) -> Void = { _ in }
}
