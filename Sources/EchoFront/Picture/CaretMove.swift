import CoreGraphics
import EchoModel

/// How the view moves to keep the caret in sight while the person types: inside a comfort zone of what shows, clear of
/// the keyboard, the row and the strip, nothing moves, so typing along a line moves the view only every few words;
/// past it the view moves the least that brings the caret back; out of view altogether, as in a new field or a line
/// wrapping back, the caret comes a third of the way across and to the middle down, so the line ahead shows. A keyboard
/// floating over what shows covers only its own part: a caret under it moves the view the least that brings it
/// ``PictureLook/caretClearance`` clear above, below or beside, and one anywhere else moves nothing for it. Kept on the
/// display. Pure.
package enum CaretMove {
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
  ///   - floating: Where Echo's keyboard floats over what shows, from its top left, in the same points; nil for none.
  ///   - look: The sizes over the picture, which say how far clear of the keyboard the caret comes.
  /// - Returns: The new top left of what shows; nil where nothing moves.
  package static func shown(
    keeping caret: CGRect,
    in shown: CGRect,
    picture: CGSize,
    clearOf floating: CGRect? = nil,
    look: PictureLook
  ) -> CGPoint? {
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
    origin = kept(origin, shown: shown.size, picture: picture)
    if let floating {
      origin = clear(caret, of: floating, by: look.caretClearance, from: origin, shown: shown.size, picture: picture)
    }
    return origin == shown.origin ? nil : origin
  }

  // The top left of what shows, kept on the picture, or a picture smaller than what shows kept inside it.
  private static func kept(_ origin: CGPoint, shown: CGSize, picture: CGSize) -> CGPoint {
    let past = CGSize(width: picture.width - shown.width, height: picture.height - shown.height)
    return CGPoint(
      x: min(max(origin.x, min(.zero, past.width)), max(.zero, past.width)),
      y: min(max(origin.y, min(.zero, past.height)), max(.zero, past.height))
    )
  }

  // What shows moved the least that brings the caret clear of the keyboard floating over it and still in sight; as
  // it was where the caret is clear already, or where no move on the picture clears it.
  private static func clear(
    _ caret: CGRect,
    of floating: CGRect,
    by clearance: CGFloat,
    from origin: CGPoint,
    shown: CGSize,
    picture: CGSize
  ) -> CGPoint {
    let seen = caret.offsetBy(dx: -origin.x, dy: -origin.y)
    let covered = floating.insetBy(dx: -clearance, dy: -clearance)
    guard seen.intersects(covered) else {
      return origin
    }
    let moves = [
      CGVector(dx: .zero, dy: seen.maxY - covered.minY),
      CGVector(dx: .zero, dy: seen.minY - covered.maxY),
      CGVector(dx: seen.maxX - covered.minX, dy: .zero),
      CGVector(dx: seen.minX - covered.maxX, dy: .zero),
    ]
    let room = CGRect(origin: .zero, size: shown)
    let clears = moves.filter { move in
      let moved = CGPoint(x: origin.x + move.dx, y: origin.y + move.dy)
      return kept(moved, shown: shown, picture: picture) == moved
        && room.contains(seen.offsetBy(dx: -move.dx, dy: -move.dy))
    }
    guard let least = clears.min(by: { abs($0.dx) + abs($0.dy) < abs($1.dx) + abs($1.dy) }) else {
      return origin
    }
    return CGPoint(x: origin.x + least.dx, y: origin.y + least.dy)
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
