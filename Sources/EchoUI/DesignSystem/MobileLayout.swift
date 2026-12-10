import SwiftUI

/// The sizes of what only iOS draws: a page of one column of sections down the page's ground, as the page for adding a
/// Mac and Settings' pages are, the bar at a sheet's top, and a row's count.
enum MobileLayout {
  /// The most the column takes across.
  static let column: CGFloat = 600
  /// From the top of the page's room to the column.
  static let columnTop: CGFloat = 40
  /// Between the column's parts.
  static let sectionGap: CGFloat = 28
  /// The most the field for this device's name takes across over Open on a Mac's page: as wide as Open at its least.
  static let nameField = ControlLayout.pageButtonMinWidth
  /// Around a sheet's bar: nearer the sheet's top and sides than a column is, with more under it than over it.
  static let sheetBarInset = EdgeInsets(top: Spacing.m, leading: 14, bottom: Spacing.l, trailing: 14)
  /// A count's badge at a row's end: its words' inset in its capsule.
  static let badgeInset = EdgeInsets(top: Spacing.xxs, leading: Spacing.s, bottom: Spacing.xxs, trailing: Spacing.s)
}
