import SwiftUI

/// Take Control's words in the keys row's place while the person watches a Mac they may control, and how it stands on
/// the pad and at the rail's foot beside a sideways picture. In the row's place its edges and height are the row's own
/// (``KeyRowFit``), never its own.
enum WatchingBarLayout {
  /// How small Take Control's words may shrink, of their size, where nothing else is left to give way.
  static let leastScale: CGFloat = 0.5
  /// How strong the control shortcut's ink is beside Take Control's words.
  static let keysInk = 0.75
  /// Take Control at the rail's foot: a round button, as large as a key, which the rail is as wide as.
  static let railButton = CapsuleButtonStyle.Size.large
  /// Between Take Control at the rail's foot and its words under it.
  static let railGap = Spacing.xs
  /// Between Take Control in the trackpad's middle and the note under it.
  static let deckGap = Spacing.s
  /// Round the words in the trackpad's middle, however short the pad.
  static let deckInset = Spacing.xs
}
