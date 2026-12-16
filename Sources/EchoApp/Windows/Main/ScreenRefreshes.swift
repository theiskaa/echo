import AppKit

/// The screen's refreshes a window moves on frame by frame (``WindowMotion``), and the time they are told in. The tests
/// hand in their own, so a move steps one frame at a time, at the moments they choose.
struct ScreenRefreshes {
  /// The time now.
  var now: () -> Duration
  /// Calls `step` on each refresh of the screen `window` is on, with the time that refresh's frame reaches the screen,
  /// from now until the function it returns is called.
  var follow: (_ window: NSWindow, _ step: @escaping (Duration) -> Void) -> () -> Void
}
