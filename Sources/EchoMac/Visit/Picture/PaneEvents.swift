import AppKit
import EchoFront
import EchoUI
import EchoWire

/// What the picture pane tells whoever runs its visits, and asks them: the viewport to ask the picture at, what the
/// person does on it, files dragged and dropped on it, the zoom kept for each display, and the other Mac's focus.
struct PaneEvents {
  /// The picture's viewport, whenever its pixels change.
  var resized: (Viewport) -> Void
  /// What the person does on the pane: the control shortcut, and the card's Cancel.
  var event: (ViewerEvent) -> Void
  /// Fit or 100% for the visit's next picture, as a zoom to type ends with the display or the picture it was of: kept,
  /// never drawn now.
  var keepScale: (ViewerScale) -> Void
  /// Files dragged over the picture, with whether they are over it; answers whether they would go there.
  var dragging: (Bool) -> Bool
  /// The drag left or ended.
  var dragEnded: () -> Void
  /// What was let go on the picture, and where.
  var dropped: (NSPasteboard, UInt16, UInt16) -> Void
  /// A click on the picture, or a key, while only watching.
  var watchingInput: () -> Void
  /// The picture's own zoom moved, by a pinch, a step or a zoom kept for the display shown: where it stands now.
  var zoomed: (ZoomStanding) -> Void
  /// The zoom kept for one of the shown Mac's displays, by its number; nil for none.
  var keptZoom: (UInt32) -> KeptZoom?
  /// Keeps the zoom for one of the shown Mac's displays, by its number, or forgets it at Fit.
  var keepZoom: (UInt32, KeptZoom?) -> Void
  /// No picture drew though the other Mac was asked for it again, a few times.
  var noPicture: () -> Void
  /// Whether the other Mac's focus is wanted, as that changes.
  var focusWanted: (Bool) -> Void
  /// Whether input that lands at a place goes to the other Mac now: false while another display is on its way, whose
  /// caret may still be of the one before.
  var placesInput: () -> Bool
  /// Whether the other Mac started the picture of the display asked for, drawn or not, so the focus it tells from now
  /// is of that display.
  var startedAsked: () -> Bool
  /// Opens the command palette, as ⌃⌘K does while input goes to the other Mac, by the tap or the picture.
  var openPalette: () -> Void
}
