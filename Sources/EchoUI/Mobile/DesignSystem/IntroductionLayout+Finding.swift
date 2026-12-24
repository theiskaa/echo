import SwiftUI

/// The page that finds a Mac, on iOS.
extension IntroductionLayout {
  /// Around the heading of what to do on the Mac, and around the card's last line: both start where its rows do.
  static let helpHeading = EdgeInsets(top: Spacing.l, leading: rowSide, bottom: 0, trailing: rowSide)
  static let helpLine = EdgeInsets(top: 14, leading: rowSide, bottom: 14, trailing: rowSide)
  /// Around Open Settings, under why Echo can't look: from the row's words it has the room under them.
  static let offButton = EdgeInsets(top: 0, leading: rowSide, bottom: rowSide, trailing: rowSide)
  /// Under the Macs found, around the question to someone whose own isn't there: it starts where a card's words do.
  static let againInset = EdgeInsets(top: 0, leading: rowSide, bottom: 0, trailing: 0)
  /// Look Again's words there: a finger's height, and as much room round them as puts them in from a card's edge.
  static let again: CGFloat = 44
  static let againSide = Spacing.m
  /// Between its symbol and its words.
  static let againGap: CGFloat = 6
}
