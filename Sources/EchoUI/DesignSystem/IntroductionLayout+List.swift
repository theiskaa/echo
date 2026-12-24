import SwiftUI

/// The introduction's lists: a card of rows (``IntroductionList``, ``IntroductionRow``).
extension IntroductionLayout {
  /// Round a row, whose sides the lines between rows keep to.
  static let rowInset = EdgeInsets(top: Spacing.m, leading: rowSide, bottom: Spacing.m, trailing: rowSide)
  static let rowSide: CGFloat = Platform.pick(mac: Spacing.xl, mobile: Spacing.l)
  /// Between a row's tile, its words and what stands at its end.
  static let rowGap: CGFloat = Platform.pick(mac: Spacing.l, mobile: Spacing.m)
  /// Between a row's title and its detail.
  static let rowDetailGap: CGFloat = Platform.pick(mac: 3, mobile: 2)
  /// A tile's symbol and its corner, as shares of its side: on iOS it is round.
  static let tileSymbol = 0.5
  static let tileCorner = Platform.pick(mac: 0.27, mobile: 0.5)
}
