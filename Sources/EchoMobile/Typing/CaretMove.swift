import CoreGraphics

/// How the view moves to keep the caret in sight while the person types: inside a comfort zone of what shows, clear of
/// the keyboard, the row and the strip, nothing moves, so typing along a line moves the view only every few words;
/// past it the view moves the least that brings the caret back; out of view altogether, as in a new field or a line
/// wrapping back, the caret comes a third of the way across and to the middle down, so the line ahead shows. Kept on
/// the display. Pure.
nonisolated enum CaretMove {
  // The comfort zone's margins, as shares of what shows: a sixth from each side, a quarter from the top and a fifth
  // from the bottom. Starting values.
  private static let side: CGFloat = 1.0 / 6
  private static let top: CGFloat = 1.0 / 4
  private static let bottom: CGFloat = 1.0 / 5
  // Where a caret out of view comes to, as shares of what shows across and down.
  private static let across: CGFloat = 1.0 / 3
  private static let down: CGFloat = 1.0 / 2

  /// Where what shows moves to keep `caret` in sight.
  ///
  /// - Parameters:
  ///   - caret: The caret, in the picture's points.
  ///   - shown: What shows of the picture, uncovered, in its points.
  ///   - picture: The picture's size, in points.
  /// - Returns: The new top left of what shows; nil where nothing moves.
  static func shown(keeping caret: CGRect, in shown: CGRect, picture: CGSize) -> CGPoint? {
    let zone = CGRect(
      x: shown.minX + shown.width * side,
      y: shown.minY + shown.height * top,
      width: shown.width * (1 - 2 * side),
      height: shown.height * (1 - top - bottom)
    )
    var origin = shown.origin
    if caret.intersects(shown) {
      origin.x += past(caret.minX, caret.maxX, zone.minX, zone.maxX)
      origin.y += past(caret.minY, caret.maxY, zone.minY, zone.maxY)
    } else {
      origin = CGPoint(x: caret.midX - shown.width * across, y: caret.midY - shown.height * down)
    }
    origin.x = min(max(origin.x, .zero), max(.zero, picture.width - shown.width))
    origin.y = min(max(origin.y, .zero), max(.zero, picture.height - shown.height))
    return origin == shown.origin ? nil : origin
  }

  // How far a span is past a zone along one way: its near end to the zone's, the least way back.
  private static func past(_ low: CGFloat, _ high: CGFloat, _ zoneLow: CGFloat, _ zoneHigh: CGFloat) -> CGFloat {
    if low < zoneLow {
      return low - zoneLow
    }
    if high > zoneHigh {
      return min(high - zoneHigh, low - zoneLow)
    }
    return .zero
  }
}
