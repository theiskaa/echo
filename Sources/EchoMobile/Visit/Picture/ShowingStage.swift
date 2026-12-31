import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Foundation

/// What the stage that shows a pane does for it (``StagePane``), written into the pane as one value as the stage is
/// made. With no stage nothing is placed, a still spans nothing, and a zoom asked is the pane's to take.
struct ShowingStage {
  /// Stands the layer and the stills over the part the pictures drawn now show, at once.
  var placed: () -> Void = {}
  /// How many of the screen's pixels across a part of the display spans at the zoom shown; nil for all of it.
  var spans: (Region?) -> CGFloat = { _ in .zero }
  /// Another display shows: whatever moves the view stops, and the stage lays out afresh about the middle kept for the
  /// new display, even at the same size and zoom. Says whether it lays out, so the size it ends at is the one told.
  var switched: () -> Bool = { false }
  /// Zooms the picture to a zoom on the settle spring, with a middle, as shares of the display, in the middle of what
  /// shows where one is given, as what zooms it says for the zoom hint, saying what it did (``StageZoomAnswer``).
  var zoom: (PictureZoom, CGPoint?, ZoomHint.Mover) -> StageZoomAnswer = { _, _, _ in .noStage }
  /// Where a part of the display, as shares of it, is on the glass, in the app window's points; nil out of a window.
  var onGlass: (CGRect) -> CGRect? = { _ in nil }
  /// Where a part of the pane's room is on the glass, in the app window's points; nil out of a window.
  var roomOnGlass: (CGRect) -> CGRect? = { _ in nil }
  /// The picture is about to fill the glass, or to leave it, told before anything of that is laid out.
  var fills: (Bool) -> Void = { _ in }
  /// Told as a finger panning the picture has rested for ``Motion/fingerRest``.
  var rested: () -> Void = {}
  /// Moves the view the least that keeps the caret, as shares of the display, in sight.
  var followCaret: (CGRect) -> Void = { _ in }
  /// Receives the Mac's pointer's shape as it changes.
  var shapes: (PointerShape) -> Void = { _ in }
  /// Opens the system's share sheet with files brought here and saved, over the stage.
  var share: ([URL]) -> Void = { _ in }
}
