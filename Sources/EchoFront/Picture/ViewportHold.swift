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
  /// The picture moves to a new fit in its room as something at the room's foot comes or goes, as the keys row on iOS;
  /// the size it ends at is told once the room has stayed as it is, only if it changed.
  case settling
  /// The device turned, upright to sideways or back, which lays the stage out more than once on iOS; the size it ends
  /// at is told once the stage has stayed at one size, only if it changed.
  case turning
  /// A device's hinge moved, or its window changed size as a fold moved the picture to another display; the size it
  /// ends at is told once the fold and the stage have stayed as they are, only if it changed.
  case folding
}
