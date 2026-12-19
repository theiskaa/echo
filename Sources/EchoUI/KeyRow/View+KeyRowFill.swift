import SwiftUI

extension View {
  /// Sets the view on a key of the keys row (``KeyRowFill``).
  ///
  /// - Parameters:
  ///   - latch: The key's latch; nil for a key that doesn't latch.
  ///   - pressed: Whether a finger presses it, or it is on.
  ///   - circle: The fill's circle across on the row; nil for a tile, as on the panel of the Mac's commands.
  /// - Returns: The view on the key.
  func keyRowFill(latch: Latch?, pressed: Bool, circle: CGFloat?) -> some View {
    modifier(KeyRowFill(latch: latch, pressed: pressed, circle: circle))
  }
}
