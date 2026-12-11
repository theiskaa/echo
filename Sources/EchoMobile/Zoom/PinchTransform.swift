import CoreGraphics

/// How a pinch shows the picture while the fingers move: the transform of the picture's view as laid out, at the top
/// left of the scroll view's content, which shows it as the scroll view's own zoom and scroll would, so nothing but
/// that one transform changes each frame, and back again once it settles. Pure.
nonisolated enum PinchTransform {
  /// The transform that shows the picture's view at `scale` with the scroll view seeming scrolled to `offset`.
  ///
  /// - Parameters:
  ///   - scale: The scale of the picture's view.
  ///   - offset: Where the scroll view would scroll to, in the scaled picture's points.
  ///   - scrolled: Where the scroll view is scrolled to now.
  ///   - size: The picture's view's size as laid out, which the transform scales about its middle.
  /// - Returns: The transform.
  static func transform(scale: CGFloat, offset: CGPoint, scrolled: CGPoint, size: CGSize) -> CGAffineTransform {
    let grown = CGSize(width: (scale - 1) * size.width / 2, height: (scale - 1) * size.height / 2)
    return CGAffineTransform(
      a: scale,
      b: .zero,
      c: .zero,
      d: scale,
      tx: scrolled.x - offset.x + grown.width,
      ty: scrolled.y - offset.y + grown.height
    )
  }

  /// Where the scroll view scrolls to, with its zoom at the transform's scale, to show the picture where the transform
  /// shows it.
  ///
  /// - Parameters:
  ///   - transform: The transform of the picture's view.
  ///   - scrolled: Where the scroll view is scrolled to now.
  ///   - size: The picture's view's size as laid out.
  /// - Returns: Where it scrolls to, in the scaled picture's points.
  static func offset(of transform: CGAffineTransform, scrolled: CGPoint, size: CGSize) -> CGPoint {
    let grown = CGSize(width: (transform.a - 1) * size.width / 2, height: (transform.d - 1) * size.height / 2)
    return CGPoint(x: scrolled.x - transform.tx + grown.width, y: scrolled.y - transform.ty + grown.height)
  }
}
