/// A gesture the trackpad's lesson teaches, in the order it teaches them.
public enum PadGesture: Int, CaseIterable, Equatable, Sendable {
  /// One finger slides to move the pointer.
  case move
  /// One finger taps to click.
  case click
  /// Two fingers slide to scroll.
  case scroll
  /// Two fingers tap to right-click.
  case rightClick
  /// One finger touches and holds, then moves, to drag.
  case drag
}
