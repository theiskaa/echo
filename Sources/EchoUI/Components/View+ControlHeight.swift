import SwiftUI

extension View {
  /// Gives a control or a row its height: fixed on the Mac, and the least it takes where text follows the person's
  /// size, so its words never stand outside it (``ControlLayout/growsWithText``).
  ///
  /// - Parameter height: Its height on the Mac, and its least elsewhere.
  /// - Returns: The view at its height.
  func controlHeight(_ height: CGFloat) -> some View {
    frame(minHeight: height, maxHeight: ControlLayout.growsWithText ? nil : height)
  }
}
