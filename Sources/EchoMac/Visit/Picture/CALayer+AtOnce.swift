import QuartzCore

extension CALayer {
  /// Changes layers at once, without the implicit animations a layer's changes get.
  ///
  /// - Parameter change: The changes.
  static func atOnce(_ change: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    change()
    CATransaction.commit()
  }
}
