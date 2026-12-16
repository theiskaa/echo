import AppKit
import EchoFront
import EchoUI
import EchoWire

/// What the picture pane tells whoever runs its visits: the viewport to ask the picture at, what the person does on it,
/// and files dragged and dropped on it.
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
  var zoomed: (ZoomStanding) -> Void = { _ in }
  /// No picture drew though the other Mac was asked for it again, a few times.
  var noPicture: () -> Void = {}
}
