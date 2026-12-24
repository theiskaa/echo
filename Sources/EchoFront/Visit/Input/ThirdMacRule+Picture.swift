extension ThirdMacRule {
  /// Whether the picture of the Mac shown may show: while a viewer controls the device, only while its own person is at
  /// the window, so what the viewer does here by itself, as a screenshot, doesn't have it, and not even then where the
  /// system draws the window itself.
  ///
  /// - Parameter drawnBySystem: Whether the system draws the window itself now, as in the Dock: that is in the picture
  ///   this device shares, as only Echo's own windows are left out of it.
  /// - Returns: Whether it may.
  package func mayShow(drawnBySystem: Bool) -> Bool {
    !isViewed || hasPerson && !drawnBySystem
  }
}
