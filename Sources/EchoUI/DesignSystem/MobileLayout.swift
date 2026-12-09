import SwiftUI

/// The sizes of a page only iOS draws: one column of sections down the page's ground, as the page for adding a Mac is.
enum MobileLayout {
  /// The most the column takes across.
  static let column: CGFloat = 600
  /// From the top of the page's room to the column.
  static let columnTop: CGFloat = 40
  /// Between the column's parts.
  static let sectionGap: CGFloat = 28
}
