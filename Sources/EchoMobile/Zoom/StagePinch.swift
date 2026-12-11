import CoreGraphics

/// A zoom of the picture under way on the stage, by fingers or a trackpad, and its settle once let go: the share of the
/// picture held under the anchor, the size it began at and how far the fingers had spread then, the size the picture's
/// view is laid out at, which the scroll view's zoom scales from while it moves, and the size shown and where the
/// anchor stands now. Pure.
nonisolated struct StagePinch {
  /// The share of the picture held under the anchor.
  let anchor: CGPoint
  /// The size it began at.
  let from: CGFloat
  /// How far the fingers had spread as it began, as the gesture measures it.
  let spread: CGFloat
  /// The size the picture's view is laid out at.
  let laidOut: CGFloat
  /// The size shown now.
  var shown: CGFloat
  /// Where the anchor stands on the stage now.
  var at: CGPoint
  /// Whether it was let go and settles.
  var settling = false

  /// The size the fingers ask for as they have spread this far: the size it began at, grown as they spread since.
  ///
  /// - Parameter spread: How far they have spread, as the gesture measures it.
  /// - Returns: The size.
  func asked(at spread: CGFloat) -> CGFloat {
    self.spread > 0 ? from * spread / self.spread : from
  }

  /// How far the scroll view's zoom scales the picture's view as laid out, to show `value`.
  ///
  /// - Parameter value: The size to show.
  /// - Returns: The scroll view's zoom.
  func scale(for value: CGFloat) -> CGFloat {
    laidOut > 0 ? value / laidOut : 1
  }
}
