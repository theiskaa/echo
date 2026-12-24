import SwiftUI

extension View {
  /// Gives a control or a row its height: fixed on the Mac, and the least it takes where text follows the person's
  /// size, so its words never stand outside it (``ControlLayout/growsWithText``).
  ///
  /// - Parameters:
  ///   - height: Its height on the Mac, and its least elsewhere.
  ///   - grows: Whether it is the least on the Mac too, as for a row whose words may take a second line.
  /// - Returns: The view at its height.
  func controlHeight(_ height: CGFloat, grows: Bool = ControlLayout.growsWithText) -> some View {
    frame(minHeight: height, maxHeight: grows ? nil : height)
  }
}
