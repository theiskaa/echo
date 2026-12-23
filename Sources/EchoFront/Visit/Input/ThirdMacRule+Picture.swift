extension ThirdMacRule {
  /// Whether the picture of the Mac shown may show: while a viewer controls the device, only to its own person at the
  /// window, so nothing the viewer does here, as a screenshot, has it, and not even then where the system draws the
  /// window itself.
  ///
  /// - Parameter drawnBySystem: Whether the system draws the window itself now, as in the Dock: that is in the picture
  ///   this device shares, as only Echo's own windows are left out of it.
  /// - Returns: Whether it may.
  package func mayShow(drawnBySystem: Bool) -> Bool {
    !isViewed || hasPerson && !drawnBySystem
  }
}
