import EchoWire

/// Which of the wire's buttons a press is, from the buttons UIKit says are pressed. A tap to click on a trackpad comes
/// with no button at all, and is the primary's, as is any press with the primary among its buttons; the secondary
/// alone is the secondary; any other is the lowest button pressed, by its own number, the middle first. Pure.
nonisolated enum PointerButton {
  // `UIEvent.ButtonMask`'s bits: the primary button 1, the secondary 2; button n has bit n - 1.
  private static let primaryBit = 1
  private static let secondaryBit = 2

  /// The wire's button for the buttons pressed.
  ///
  /// - Parameter mask: The bits of `UIEvent.ButtonMask`.
  /// - Returns: The button's number.
  static func wire(_ mask: Int) -> UInt8 {
    if mask == 0 || mask & primaryBit != 0 {
      return Click.primary
    }
    if mask & secondaryBit != 0 {
      return Click.secondary
    }
    return UInt8(clamping: mask.trailingZeroBitCount)
  }
}
