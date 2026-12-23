import SwiftUI

extension IntroductionLayout {
  /// The card of a Mac found: the least it takes down, around what it holds, and its tile and symbol.
  static let foundCard: CGFloat = 72
  static let foundInset = EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: Spacing.l)
  static let foundTile: CGFloat = 40
  static let foundSymbol: CGFloat = 18
  /// Around what to do where the person's own Mac isn't there: its words start where a card's do.
  static let notHereInset = EdgeInsets(top: 0, leading: Spacing.l, bottom: 0, trailing: Spacing.xs)
}
