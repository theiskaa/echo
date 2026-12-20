import CoreGraphics

extension ViewerWords {
  /// The zoom hint's words for a zoom, as a person sees it: "Fit", "Actual size", or how many times Fit it is
  /// (``ZoomHint``).
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  /// - Returns: The words.
  package static func zoomHint(_ value: CGFloat, fit: CGFloat) -> String {
    ZoomHint.figure(value, fit: fit, fitName: Self.fit, actualName: actualSizeHint)
  }
}
