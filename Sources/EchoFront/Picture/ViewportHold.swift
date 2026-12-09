/// Why the picture's viewport waits: each is held and let go on its own, so one ending never lets go of another.
package enum ViewportHold: Hashable {
  /// The person is resizing the window.
  case resizing
  /// The window is entering or leaving full screen.
  case fullScreen
  /// The window moves to fit its picture, to a new shape or to its frame after full screen, whose size was told before
  /// it set off.
  case fitting
  /// The window is away from the foreground, where the system may report sizes it never shows, such as the app
  /// switcher's turned one; the size it comes back at is told once it is back, only if it changed.
  case background
}
