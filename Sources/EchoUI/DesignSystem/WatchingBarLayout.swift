import SwiftUI

/// Take Control's words in the keys row's place while the person watches a Mac they may control, and how it stands on
/// the pad and at the rail's foot beside a sideways picture. In the row's place its edges and height are the row's own
/// (``KeyRowFit``), never its own.
enum WatchingBarLayout {
  /// How small Take Control's words may shrink, of their size, where nothing else is left to give way.
  static let leastScale: CGFloat = 0.5
  /// How strong the control shortcut's ink is beside Take Control's words.
  static let keysInk = 0.75
  /// Between Take Control at the rail's foot and its words under it.
  static let railGap = Spacing.xs
  /// Those words from the rail's edges, so in full screen they keep clear of their card's, its round foot too.
  static let railWordsInset = Spacing.xs
  /// Under those words in their card in full screen, of its width: as near its round foot as words as wide as they get
  /// stay inside it at every text size.
  static let railCardFoot = 0.27
  /// Between Take Control in the trackpad's middle and the words under it.
  static let deckGap = Spacing.s
  /// Round the words in the trackpad's middle, however short the pad.
  static let deckInset = Spacing.xs
  /// The symbol over those words: its tile, as the home's rows have, and under it, which is also the least over it and
  /// under the words, so it goes before they touch the pad's edge.
  static let deckTile = HomeLayout.tile
  static let deckTileIcon = HomeLayout.tileIcon
  static let deckTileCorner = HomeLayout.tileCorner
  static let deckTileGap = Spacing.m
  /// Between what the trackpad is and how to use it.
  static let deckLineGap = Spacing.xs
}
