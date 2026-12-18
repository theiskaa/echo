import CoreGraphics
import EchoFront

/// Where the picture's scroll view goes at 100%, in the picture's own points, whose origin is at its bottom left: to
/// keep the caret in sight as ``CaretMove`` says, and to stand about a place as a zoom to type comes. Along a way the
/// window shows the whole picture, as a narrow display in a wide window, nothing moves: the clip view keeps it in the
/// middle. Pure.
nonisolated enum CaretClip {
  /// The clip view's new origin that keeps `caret` in sight, where it went since `last` saying where it comes back to.
  ///
  /// - Parameters:
  ///   - caret: The caret, as shares of the display from its top left.
  ///   - last: The caret kept in sight before, in the same shares; nil for none.
  ///   - shown: What shows of the picture: the clip view's bounds, in the picture's points.
  ///   - picture: The picture's size, in points.
  /// - Returns: The new origin; nil where nothing moves.
  static func origin(keeping caret: CGRect, after last: CGRect? = nil, shown: CGRect, picture: CGSize) -> CGPoint? {
    guard picture.width > 0, picture.height > 0 else {
      return nil
    }
    let fromTop = CGRect(
      x: shown.minX,
      y: picture.height - shown.maxY,
      width: shown.width,
      height: shown.height
    )
    guard
      let moved = CaretMove.shown(
        keeping: box(caret, on: picture),
        after: last.map { box($0, on: picture) },
        in: fromTop,
        picture: picture,
        look: .tokens
      )
    else {
      return nil
    }
    let top = shown.height < picture.height ? moved.y : fromTop.minY
    let origin = CGPoint(
      x: shown.width < picture.width ? moved.x : shown.minX,
      y: picture.height - top - shown.height
    )
    return origin == shown.origin ? nil : origin
  }

  // A box as shares of the display from its top left, in the points of a picture `size` large.
  private static func box(_ shares: CGRect, on size: CGSize) -> CGRect {
    CGRect(
      x: shares.minX * size.width,
      y: shares.minY * size.height,
      width: shares.width * size.width,
      height: shares.height * size.height
    )
  }

  /// The clip view's origin that stands `place` in the middle of what shows, kept on the picture.
  ///
  /// - Parameters:
  ///   - place: The place, as shares of the display from its top left.
  ///   - shown: The size of what shows, in the picture's points.
  ///   - picture: The picture's size, in points.
  /// - Returns: The origin.
  static func origin(about place: CGPoint, shown: CGSize, picture: CGSize) -> CGPoint {
    let x = place.x * picture.width - shown.width / 2
    let y = (1 - place.y) * picture.height - shown.height / 2
    return CGPoint(
      x: min(max(x, .zero), max(.zero, picture.width - shown.width)),
      y: min(max(y, .zero), max(.zero, picture.height - shown.height))
    )
  }
}
