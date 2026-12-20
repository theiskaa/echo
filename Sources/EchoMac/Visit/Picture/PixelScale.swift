import CoreGraphics

/// This Mac's pixels for each of its points where the picture is drawn, and sizes and frames turned between the two.
/// Pure.
nonisolated struct PixelScale: Equatable {
  /// The pixels for each point.
  let factor: CGFloat

  /// Creates the scale.
  ///
  /// - Parameter factor: The pixels for each point.
  init(_ factor: CGFloat) {
    self.factor = factor
  }

  /// A size in points, in pixels.
  ///
  /// - Parameter size: The size, in points.
  /// - Returns: It in pixels.
  func pixels(_ size: CGSize) -> CGSize {
    CGSize(width: size.width * factor, height: size.height * factor)
  }

  /// A size in pixels, in points.
  ///
  /// - Parameter size: The size, in pixels.
  /// - Returns: It in points.
  func points(_ size: CGSize) -> CGSize {
    CGSize(width: size.width / factor, height: size.height / factor)
  }

  /// A frame in pixels, in points.
  ///
  /// - Parameter rect: The frame, in pixels.
  /// - Returns: It in points.
  func points(_ rect: CGRect) -> CGRect {
    CGRect(origin: CGPoint(x: rect.minX / factor, y: rect.minY / factor), size: points(rect.size))
  }
}
