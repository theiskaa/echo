import AppKit
import QuartzCore

/// What a display link calls on each refresh of the screen (``ScreenRefreshes/live``): it tells the time that
/// refresh's frame reaches the screen. The link holds it until it is invalidated.
final class RefreshTarget: NSObject {
  private let step: @MainActor @Sendable (Duration) -> Void

  /// Tells `step` each refresh's time.
  ///
  /// - Parameter step: Told the time each refresh's frame reaches the screen.
  init(_ step: @escaping @MainActor @Sendable (Duration) -> Void) {
    self.step = step
  }

  /// One refresh of the screen.
  ///
  /// - Parameter link: The link, whose target time is the refresh's frame's.
  @objc func refresh(_ link: CADisplayLink) {
    step(.seconds(link.targetTimestamp))
  }
}
