import SwiftUI

extension View {
  /// Gives what a held finger lifts into its menu the shape it is drawn in, so it doesn't lift as a square. A Mac's
  /// menu opens without a lift, so there it changes nothing.
  ///
  /// - Parameter corner: The corner of the shape it is drawn in.
  /// - Returns: The view, lifting in that shape.
  func menuLift(corner: CGFloat) -> some View {
    #if os(iOS)
      contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: corner))
    #else
      self
    #endif
  }
}
