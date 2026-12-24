import SwiftUI

extension View {
  /// Gives what a held finger lifts into its menu the shape it is drawn in, so it doesn't lift as a square. A Mac's
  /// menu opens without a lift, so there it changes nothing.
  ///
  /// - Parameter corner: The corner of the shape it is drawn in.
  /// - Returns: The view, lifting in that shape.
  func menuLift(corner: CGFloat) -> some View {
    menuLift(RoundedRectangle(cornerRadius: corner))
  }

  /// Gives what a held finger lifts into its menu a shape, as ``menuLift(corner:)`` does.
  ///
  /// - Parameter shape: What lifts.
  /// - Returns: The view, lifting in that shape.
  func menuLift(_ shape: some Shape) -> some View {
    #if os(iOS)
      contentShape(.contextMenuPreview, shape)
    #else
      self
    #endif
  }
}
