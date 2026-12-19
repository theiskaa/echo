import AppKit
import EchoWire

/// The window the picture pane is in, as the pane needs it: the window itself, once it is made, and what it does as
/// the picture's card, shape, visit and control change. The pane lives as long as the app and its window is made the
/// first time it is wanted, so until then there is none to ask or tell.
struct PaneWindow {
  /// The window, once it is made. Asked for here, as AppKit's own reference from a view to its window is unsafe to
  /// read.
  var window: () -> NSWindow?
  /// The picture's card came, went or moved, so a card of the window's own stands clear of it.
  var cardMoved: () -> Void
  /// A display of a new shape arrived at Fit, before the picture's size is told: a window grows to its shape, telling
  /// the size it goes to ahead (``PicturePane/tellAhead(room:)``) and holding the rest meanwhile; full screen keeps
  /// its room.
  var reshaped: (DisplayInfo) -> Void
  /// A visit ended, its picture gone: the window goes back to the frame it had before the visit.
  var ended: () -> Void
  /// Control started or stopped reaching the other Mac: in full screen the screen's edges follow it.
  var controlChanged: () -> Void
}
