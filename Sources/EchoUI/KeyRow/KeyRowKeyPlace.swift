import SwiftUI

/// Where a key of the keys row stands in the window, where the device's watches find it, and in the row's room
/// (``KeyRowLayout/rowSpace``), where the row takes points: measured together, so the two never disagree.
struct KeyRowKeyPlace: Equatable {
  let inWindow: CGRect
  private let inRow: CGRect

  init(_ proxy: GeometryProxy) {
    inWindow = proxy.frame(in: .global)
    inRow = proxy.frame(in: KeyRowLayout.rowSpace)
  }

  /// A point in the window, in the row's room.
  func row(_ point: CGPoint) -> CGPoint {
    CGPoint(x: point.x + inRow.minX - inWindow.minX, y: point.y + inRow.minY - inWindow.minY)
  }
}
