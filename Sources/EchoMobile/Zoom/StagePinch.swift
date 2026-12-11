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
  /// Whether it went past Fit, and the picture took its whole room, which it does once.
  var tookRoom = false

  /// How far a pinch's fingers had spread as it began, as its gesture measures it: none, as they landed. A pinch the
  /// stage lets through only once the fingers have spread a little counts from their landing all the same, so the
  /// picture is at once where they say rather than losing what they spread first.
  static let landed: CGFloat = 1

  /// The size the fingers ask for as they have spread this far: the size it began at, grown as they spread since.
  ///
  /// - Parameter spread: How far they have spread, as the gesture measures it.
  /// - Returns: The size.
  func asked(at spread: CGFloat) -> CGFloat {
    self.spread > 0 ? from * spread / self.spread : from
  }

  /// Where the picture scrolls to, at a scale of its view as laid out, so the anchor stays where it stands: the
  /// anchor's share of the picture under it, but a picture narrower than what shows centred across, and one shorter at
  /// its top.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view.
  ///   - picture: The picture's view's size as laid out, in points.
  ///   - room: What shows of the stage, uncovered, in points.
  ///   - at: Where the anchor stands, from the top left of what shows.
  /// - Returns: The top left of what shows, in the scaled picture's points.
  func offset(scale: CGFloat, picture: CGSize, room: CGSize, at: CGPoint) -> CGPoint {
    let size = CGSize(width: picture.width * scale, height: picture.height * scale)
    return CGPoint(
      x: size.width < room.width ? -(room.width - size.width) / 2 : anchor.x * size.width - at.x,
      y: size.height <= room.height ? .zero : anchor.y * size.height - at.y
    )
  }

  /// How far the scroll view's zoom scales the picture's view as laid out, to show `value`.
  ///
  /// - Parameter value: The size to show.
  /// - Returns: The scroll view's zoom.
  func scale(for value: CGFloat) -> CGFloat {
    laidOut > 0 ? value / laidOut : 1
  }
}
