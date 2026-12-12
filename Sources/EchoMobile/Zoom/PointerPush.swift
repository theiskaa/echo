import CoreGraphics

/// How Trackpad mode's pointer moves the view of a zoomed picture: inside a margin along each edge of what shows,
/// nothing moves; once it goes past a margin's line, the view moves by exactly as far as it went past, in the same
/// frame, so the pointer stays on the line and the finger seems to drag the view, and it stops the moment the finger
/// does. A pointer out of view brings the view to it as it next moves, and one the view left behind as it moved
/// without it, as a drag in the map moves it, comes back to the margin's line nearest it, so a click never lands on
/// what doesn't show. Pure.
nonisolated enum PointerPush {
  // The margin: a sixth of what shows, never less than 32 points nor more than 96.
  private static let share: CGFloat = 6
  private static let least: CGFloat = 32
  private static let most: CGFloat = 96

  /// The margin along an edge of what shows.
  ///
  /// - Parameter length: What shows across, for the sides, or down, for the top and bottom, in points.
  /// - Returns: The margin, in points.
  static func margin(_ length: CGFloat) -> CGFloat {
    min(max(length / share, least), most)
  }

  /// How far the view moves for the pointer where it is now.
  ///
  /// - Parameters:
  ///   - pointer: Where the pointer is, on the stage.
  ///   - shown: What shows of the picture, on the stage.
  /// - Returns: How far, across and down, in points; none inside the margins.
  static func push(_ pointer: CGPoint, in shown: CGRect) -> CGVector {
    CGVector(
      dx: past(pointer.x, from: shown.minX, to: shown.maxX, margin: margin(shown.width)),
      dy: past(pointer.y, from: shown.minY, to: shown.maxY, margin: margin(shown.height))
    )
  }

  /// Where the pointer comes back to once the view moved without it: the nearest point inside the margins of what
  /// shows, or where it is while it shows.
  ///
  /// - Parameters:
  ///   - pointer: Where the pointer is, on the stage.
  ///   - shown: What shows of the picture, on the stage.
  /// - Returns: Where it comes back to; nil while it shows.
  static func kept(_ pointer: CGPoint, in shown: CGRect) -> CGPoint? {
    guard !shown.contains(pointer) else {
      return nil
    }
    let push = push(pointer, in: shown)
    return CGPoint(x: pointer.x - push.dx, y: pointer.y - push.dy)
  }

  // How far a place along one way is past either margin's line.
  private static func past(_ place: CGFloat, from low: CGFloat, to high: CGFloat, margin: CGFloat) -> CGFloat {
    if place < low + margin {
      return place - (low + margin)
    }
    return place > high - margin ? place - (high - margin) : .zero
  }
}
