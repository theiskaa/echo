import CoreGraphics
import EchoModel

/// How the view moves to keep the caret in sight while the person types (``CaretZone``): inside a band of what shows,
/// clear of the keyboard, the row and the strip, nothing moves; past the band the view puts the caret back a little in
/// from its edge rather than on it, so typing along a line moves the view once every few words, by the same amount
/// however far past the edge the caret went. Where it went since the caret kept in sight before decides where it
/// comes back to: along its line, a little back from the edge it crossed; to a line near it, as a line wrapping or a
/// Return, near the line's start and halfway down; anywhere else, as a new field, a third of the way across and halfway
/// down. A caret told again a little apart is the one before. A keyboard floating over what shows covers only its own
/// part: a caret under it moves the view the least that brings it ``PictureLook/caretClearance`` clear above, below or
/// beside, and one anywhere else moves nothing for it. Kept on the display, and over a window the person chose and
/// types in: nothing moves a way all of the window shows, and the other way no further than its edges. Pure.
package enum CaretMove {
  /// Where the caret went since the one kept in sight before.
  enum Jump: Equatable {
    /// Along the same line.
    case along
    /// To a line near it.
    case line
    /// Anywhere else, or nothing was kept in sight before.
    case place
  }

  /// Where what shows moves to keep `caret` in sight.
  ///
  /// - Parameters:
  ///   - caret: The caret, in the picture's points.
  ///   - last: The caret the view kept in sight before, in the same points; nil for none, as in a new field.
  ///   - shown: What shows of the picture, uncovered, in its points.
  ///   - picture: The picture's size, in points.
  ///   - window: The window the person chose, with the caret in it, in the same points; nil for none.
  ///   - floating: Where Echo's keyboard floats over what shows, from its top left, in the same points; nil for none.
  ///   - look: The sizes over the picture, which say where the caret may go and how far clear of the keyboard it
  ///     comes.
  /// - Returns: The new top left of what shows; nil where nothing moves.
  package static func shown(
    keeping caret: CGRect,
    after last: CGRect? = nil,
    in shown: CGRect,
    picture: CGSize,
    over window: CGRect? = nil,
    clearOf floating: CGRect? = nil,
    look: PictureLook
  ) -> CGPoint? {
    let zone = look.caretZone
    let (caret, jump) = jump(to: caret, after: last, zone: zone)
    let across = (low: 1 - zone.start, high: zone.start)
    let down = (low: zone.top, high: zone.bottom)
    let comesAcross: (low: CGFloat, high: CGFloat)
    let comesDown: (low: CGFloat, high: CGFloat)
    switch jump {
    case .along:
      comesAcross = (1 - zone.land, zone.land)
      comesDown = down
    case .line:
      comesAcross = (zone.lineStart, zone.land)
      comesDown = (zone.down, zone.down)
    case .place:
      comesAcross = (zone.across, zone.across)
      comesDown = (zone.down, zone.down)
    }
    var origin = shown.origin
    origin.x += past(caret.minX - shown.minX, caret.maxX - shown.minX, shown.width, band: across, comes: comesAcross)
    origin.y += past(caret.minY - shown.minY, caret.maxY - shown.minY, shown.height, band: down, comes: comesDown)
    if let window {
      origin.x = held(origin.x, shown.minX...shown.maxX, over: window.minX...window.maxX)
      origin.y = held(origin.y, shown.minY...shown.maxY, over: window.minY...window.maxY)
    }
    origin = kept(origin, shown: shown.size, picture: picture)
    if let floating {
      origin = clear(caret, of: floating, by: look.caretClearance, from: origin, shown: shown.size, picture: picture)
    }
    return origin == shown.origin ? nil : origin
  }

  /// A box given as shares of the display, as the Mac tells a caret, in the points of a picture `size` large, as
  /// ``shown(keeping:after:in:picture:over:clearOf:look:)`` takes it.
  ///
  /// - Parameters:
  ///   - shares: The box, as shares of the display from its top left.
  ///   - size: The picture's size, in points.
  /// - Returns: The box, in the picture's points.
  package static func box(_ shares: CGRect, on size: CGSize) -> CGRect {
    CGRect(
      x: shares.minX * size.width,
      y: shares.minY * size.height,
      width: shares.width * size.width,
      height: shares.height * size.height
    )
  }

  /// Where the caret went since `last`, and the caret to keep in sight: `last` itself where no edge moved by
  /// ``CaretZone/still`` or more.
  ///
  /// - Parameters:
  ///   - caret: The caret.
  ///   - last: The caret kept in sight before; nil for none.
  ///   - zone: Where the caret may go.
  /// - Returns: The caret to keep in sight, and where it went.
  static func jump(to caret: CGRect, after last: CGRect?, zone: CaretZone) -> (caret: CGRect, jump: Jump) {
    guard let last else {
      return (caret, .place)
    }
    let moves = [caret.minX - last.minX, caret.maxX - last.maxX, caret.minY - last.minY, caret.maxY - last.maxY]
    if moves.allSatisfy({ abs($0) < zone.still }) {
      return (last, .along)
    }
    let shared = min(caret.maxY, last.maxY) - max(caret.minY, last.minY)
    if shared * 2 >= min(caret.height, last.height) {
      return (caret, .along)
    }
    let near = abs(caret.midY - last.midY) <= zone.lines * max(caret.height, last.height)
    return (caret, near ? .line : .place)
  }

  // How near a window's edge what shows ends, in points, and still shows all of it: its place is told in steps, and
  // what shows rests on whole pixels.
  private static let edge: CGFloat = 1

  // Where what shows starts one way, wanted at `start`: where it does already while all of the window shows that way,
  // else no further than the window's ends.
  private static func held(
    _ start: CGFloat,
    _ shown: ClosedRange<CGFloat>,
    over window: ClosedRange<CGFloat>
  ) -> CGFloat {
    guard shown.lowerBound > window.lowerBound + edge || shown.upperBound < window.upperBound - edge else {
      return shown.lowerBound
    }
    let last = window.upperBound - (shown.upperBound - shown.lowerBound)
    return last < window.lowerBound ? start : min(max(start, window.lowerBound), last)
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

  // How far what shows moves along one way for a span from `low` to `high` in a room `length` long, both from what
  // shows' start: past the band's low share its low end comes to the low share it comes back to; past the band's high
  // share its high end comes to the high one, but never so far its low end passes the low one; inside, nothing.
  private static func past(
    _ low: CGFloat,
    _ high: CGFloat,
    _ length: CGFloat,
    band: (low: CGFloat, high: CGFloat),
    comes: (low: CGFloat, high: CGFloat)
  ) -> CGFloat {
    if low < length * band.low {
      return low - length * comes.low
    }
    if high > length * band.high {
      return min(high - length * comes.high, low - length * comes.low)
    }
    return .zero
  }
}
