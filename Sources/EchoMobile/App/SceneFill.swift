import CoreGraphics

/// Whether a window fills its screen: it does when it is as large as the screen. That holds in full screen, on any
/// device and however it is turned, and for no window that stands among others or beside another app. Pure, so the
/// rule is tested without a scene.
nonisolated enum SceneFill {
  /// Whether a window fills its screen.
  ///
  /// - Parameters:
  ///   - window: The window's size, in points.
  ///   - screen: Its screen's size, in points.
  /// - Returns: Whether the window has the whole screen.
  static func fills(window: CGSize, screen: CGSize) -> Bool {
    window == screen
  }
}
