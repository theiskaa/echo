import SwiftUI

/// The room a page of the introduction gives its middle, which draws itself by it alone.
struct IntroductionMiddle: Equatable, Sendable {
  /// How wide the middle is.
  let width: CGFloat
  /// Whether its two halves stand beside each other; else one under the other, each as wide as the middle.
  let isSplit: Bool
  /// How wide a half is.
  let half: CGFloat
  /// Between the two halves, whichever way they stand; over a fold down the room, as wide as that.
  let gap: CGFloat
  /// The least height of a half, for two cards that are as tall as each other; 0 where each is as tall as its words.
  let halfHeight: CGFloat
  /// Whether there is room for its picture: without it, it draws its words and controls alone. The Mac's choices
  /// draw theirs only while they also stand beside each other (``isSplit``).
  let showsPicture: Bool
  /// Whether it stands beside the page's words, as on a phone on its side; else under them.
  let isBeside: Bool

  /// Places the two halves: `middle.halves { first; second }`.
  var halves: AnyLayout {
    isSplit ? AnyLayout(HStackLayout(alignment: .top, spacing: gap)) : AnyLayout(VStackLayout(spacing: gap))
  }
}
