import SwiftUI

/// The card under the picture while the person watches a Mac they may control: its gaps, Take Control's width, and the
/// pill it is over the picture's foot where the room under the picture has no space for it.
enum WatchingCardLayout {
  /// Between the symbol, the title and the line.
  static let gap = Spacing.s
  /// Above Take Control.
  static let buttonGap = Spacing.l
  /// Take Control's width, its edges included: a thumb's reach across the card's middle.
  static let button: CGFloat = 260
  /// Inside the card's edge.
  static let padding = Spacing.l
  /// Take Control's size in the pill: a large button, a whole finger tall on iOS and in the room's button's type, so
  /// over the picture's foot it reads as the main action as it does in the room.
  static let pillButton = CapsuleButtonStyle.Size.large
  /// Inside the pill's edge.
  static let pillPadding = Spacing.xs
  /// Before the pill's words, more than inside its other edges.
  static let pillLead = Spacing.l
  /// Between the pill's words and its button.
  static let pillGap = Spacing.m
  /// The least room kept between the pill and the picture's sides.
  static let pillInset = Spacing.m
  /// How small Take Control's words may shrink in the pill, of their size, where nothing else is left to give way.
  static let leastScale: CGFloat = 0.5
  /// How strong the control shortcut's ink is beside Take Control's words.
  static let keysInk = 0.75
  /// How small the card's words and button grow from as they come in, and shrink to as they go, of their size.
  static let from: CGFloat = 0.92
}
