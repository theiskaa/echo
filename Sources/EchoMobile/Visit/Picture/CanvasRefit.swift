import CoreGraphics

/// How the picture's view takes a new size as its card glides to a new fit, as the device turns or the keys row comes
/// or goes: it is laid out at the new size at once, and drawn from the size it showed, by a scale about its middle and
/// a middle moved with it so its top left stays put, both going to rest in the card's own animation. So what it draws
/// grows or shrinks with the card, its edge and its ring as one, rather than snapping inside them. Outside an animation
/// the rest is taken at once, and nothing moves. Pure.
nonisolated enum CanvasRefit {
  /// Where the view's middle stands and how it is scaled to show the size it had, laid out at its new size.
  ///
  /// - Parameters:
  ///   - shown: The size it showed, as drawn now.
  ///   - size: The size it is laid out at now.
  /// - Returns: Its middle, at its scroll view's top left, and its scale; at rest where either size is empty.
  static func start(shown: CGSize, size: CGSize) -> (center: CGPoint, transform: CGAffineTransform) {
    guard shown.width > 0, shown.height > 0, size.width > 0, size.height > 0 else {
      return rest(size)
    }
    return (
      CGPoint(x: shown.width / 2, y: shown.height / 2),
      CGAffineTransform(scaleX: shown.width / size.width, y: shown.height / size.height)
    )
  }

  /// Where the view's middle stands and how it is scaled at rest, at its scroll view's top left.
  ///
  /// - Parameter size: The size it is laid out at.
  /// - Returns: Its middle and its scale.
  static func rest(_ size: CGSize) -> (center: CGPoint, transform: CGAffineTransform) {
    (CGPoint(x: size.width / 2, y: size.height / 2), .identity)
  }
}
