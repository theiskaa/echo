/// A gesture the trackpad's lesson teaches, in the order it teaches them. A whole drag is three: its start, a regrip
/// and its drop.
public enum PadGesture: Int, CaseIterable, Equatable, Sendable {
  /// One finger slides to move the pointer.
  case move
  /// One finger taps to click.
  case click
  /// Two fingers slide to scroll.
  case scroll
  /// Two fingers tap to right-click.
  case rightClick
  /// One finger taps, touches again and rests a moment, then moves, to drag.
  case drag
  /// The dragging finger lifts and comes back at once, carrying the drag on.
  case regrip
  /// A tap drops what is dragged.
  case drop
}
