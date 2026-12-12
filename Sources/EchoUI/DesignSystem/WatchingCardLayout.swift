import SwiftUI

/// The card under the picture while the person watches a Mac they may control: its gaps, Take Control's width, and the
/// pill it is over the picture's foot where the room under the picture has no space for it.
enum WatchingCardLayout {
  /// Between the symbol, the title and the line.
  static let gap = Spacing.s
  /// Above Take Control.
  static let buttonGap = Spacing.l
  /// Take Control's width, a thumb's reach across the card's middle.
  static let button: CGFloat = 260
  /// Inside the card's edge.
  static let padding = Spacing.l
  /// Inside the pill's edge, and between its words and its button.
  static let pillPadding = Spacing.xs
  static let pillLead = Spacing.l
  static let pillGap = Spacing.m
  /// How strong the control shortcut's ink is beside Take Control's words.
  static let keysInk = 0.75
  /// How small the card's words and button grow from as they come in, and shrink to as they go, of their size.
  static let from: CGFloat = 0.92
}
