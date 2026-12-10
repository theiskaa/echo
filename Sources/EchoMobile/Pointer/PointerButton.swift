import EchoWire

/// Which of the wire's buttons a press is, from the buttons UIKit says are pressed: the primary, the secondary, else
/// the middle. Pure.
nonisolated enum PointerButton {
  // `UIEvent.ButtonMask`'s bits: the primary button 1, the secondary 2.
  private static let primaryBit = 1
  private static let secondaryBit = 2

  /// The wire's button for the buttons pressed.
  ///
  /// - Parameter mask: The bits of `UIEvent.ButtonMask`.
  /// - Returns: The button's number.
  static func wire(_ mask: Int) -> UInt8 {
    if mask & primaryBit != 0 {
      return Click.primary
    }
    return mask & secondaryBit != 0 ? Click.secondary : Click.middle
  }
}
