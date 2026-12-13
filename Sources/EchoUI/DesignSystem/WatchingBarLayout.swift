import SwiftUI

/// The bar in the keys row's place while the person watches a Mac they may control: its insets and gaps, and how
/// Take Control stands at the rail's foot beside a sideways picture. Its edges, height and corner are the row's own
/// (``KeyRowFit``), never its own.
enum WatchingBarLayout {
  /// Take Control inside the bar's edge, as a key stands inside its card.
  static let inset = KeyRowLayout.padding
  /// Before the eye, from the bar's leading edge.
  static let lead = Spacing.s
  /// Between the eye and the note.
  static let gap = Spacing.s
  /// The least room between the note and Take Control.
  static let buttonGap = Spacing.s
  /// How small Take Control's words may shrink, of their size, where nothing else is left to give way.
  static let leastScale: CGFloat = 0.5
  /// How strong the control shortcut's ink is beside Take Control's words.
  static let keysInk = 0.75
  /// Take Control at the rail's foot: a round button, a page's main action's size.
  static let railButton = CapsuleButtonStyle.Size.page
  /// Between Take Control at the rail's foot and its words under it.
  static let railGap = Spacing.xs
  /// Between Take Control in the trackpad's middle and the note under it.
  static let deckGap = Spacing.s
}
