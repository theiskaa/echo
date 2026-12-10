import SwiftUI

extension View {
  /// Sets the view on a key of the keys row (``RowKeyFace``).
  ///
  /// - Parameters:
  ///   - latch: The key's latch; nil for a key that doesn't latch.
  ///   - pressed: Whether a finger presses it, or it is on.
  /// - Returns: The view on the key.
  func rowKeyFace(latch: Latch?, pressed: Bool) -> some View {
    modifier(RowKeyFace(latch: latch, pressed: pressed))
  }
}
