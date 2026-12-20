import CoreGraphics

/// How a zoom under way shows the picture's view without laying it out: a transform of what the view holds, as laid out
/// and scrolled, that shows it at another size and scroll, in the view's own points, whose origin is at its foot. At
/// rest the view is laid out there and the transform goes, with nothing moving between the two. Pure.
nonisolated enum ZoomTransform {
  /// The transform that shows the view, laid out at `laidOut` and scrolled to `scrolled`, at `size` with `offset` the
  /// top left of what shows.
  ///
  /// - Parameters:
  ///   - laidOut: The view's size as laid out, in points.
  ///   - scrolled: The clip view's origin, in the view's points.
  ///   - room: The size of what shows, in points.
  ///   - size: The size the picture shows at, in points.
  ///   - offset: The top left of what shows, in the shown picture's points from its own top left.
  /// - Returns: The transform.
  static func transform(
    laidOut: CGSize,
    scrolled: CGPoint,
    room: CGSize,
    size: CGSize,
    offset: CGPoint
  ) -> CGAffineTransform {
    guard laidOut.width > 0, laidOut.height > 0 else {
      return .identity
    }
    let scale = (x: size.width / laidOut.width, y: size.height / laidOut.height)
    return CGAffineTransform(
      a: scale.x,
      b: .zero,
      c: .zero,
      d: scale.y,
      tx: scrolled.x - offset.x,
      ty: scrolled.y + room.height - size.height + offset.y
    )
  }
}
