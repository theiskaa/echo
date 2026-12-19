import CoreGraphics

/// The stage's size in the screen's own pixels: its points times the screen's native scale, rounded. Under Display
/// Zoom a point is drawn at a scale other than the one it is laid out at, so the picture is asked for, and drawn, at
/// the panel's pixels rather than the points' scale, and is never resampled on its way there.
nonisolated enum StagePixels {
  /// The pixels a stage of `points` covers.
  ///
  /// - Parameters:
  ///   - points: The stage's size in points.
  ///   - nativeScale: The screen's pixels per point as the panel draws them.
  /// - Returns: The size in whole pixels.
  static func of(_ points: CGSize, nativeScale: CGFloat) -> CGSize {
    let width = points.width * nativeScale
    let height = points.height * nativeScale
    return CGSize(width: width.rounded(), height: height.rounded())
  }
}
