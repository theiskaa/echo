import SwiftUI

/// One finger of a gesture as the trackpad's lesson draws it at a moment of its loop (``LessonFigure``).
struct LessonFinger: Equatable {
  /// Where it is, in the figure's points.
  var at: CGPoint
  /// How much of it shows, 0 lifted to 1 down.
  var shown: Double
  /// How far it presses, 0 resting to 1 at its deepest.
  var press: Double = 0
  /// How far the ring of its tap has spread, 0 to 1; nil for none.
  var ripple: Double?
  /// How much of its hold has passed, 0 to 1, drawn as a ring filling round it; nil for none.
  var hold: Double?
  /// Whether it drags, its button down.
  var drags = false
}
