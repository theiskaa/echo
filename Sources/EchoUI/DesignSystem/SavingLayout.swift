import SwiftUI

/// The card the saving mark opens.
enum SavingLayout {
  /// The card the saving mark opens: the most it takes across, and at an accessibility text size, its inset, and the
  /// gaps between its title, its lines and its switch, and between two lines.
  static let savingCard: CGFloat = 340
  static let savingCardWide: CGFloat = 560
  /// The most the card takes across: its width in a Mac's popover; on iOS, all it is given, as a sheet's whole width,
  /// a popover there taking the card's ideal width.
  static let savingCardMost = Platform.pick(mac: savingCard, mobile: CGFloat.infinity)
  static let savingCardInset = Spacing.xl
  static let savingCardGap = Spacing.l
  static let savingLineGap = Spacing.xs
}
