import CoreGraphics

/// How a page is drawn so a part of it lies where another stood (``StageFlight``). Pure.
nonisolated enum FlightPath {
  /// The transform of a page about its middle that brings a part of it from one place to another of the same shape.
  ///
  /// - Parameters:
  ///   - from: Where the part is on the page as laid out.
  ///   - to: Where it is to lie.
  ///   - page: The page.
  /// - Returns: The transform.
  static func transform(from: CGRect, to: CGRect, in page: CGRect) -> CGAffineTransform {
    let scale = to.width / from.width
    let x = to.minX - page.midX + (page.midX - from.minX) * scale
    let y = to.minY - page.midY + (page.midY - from.minY) * scale
    return CGAffineTransform(translationX: x, y: y)
      .scaledBy(x: scale, y: scale)
  }
}
