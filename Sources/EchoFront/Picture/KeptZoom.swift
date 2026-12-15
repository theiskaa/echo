import CoreGraphics

/// A zoom kept for one Mac's display, so the next visit opens straight into it: its size, in screen points for each of
/// the Mac's points, and the middle of what showed, as shares of the display.
package struct KeptZoom: Codable, Equatable {
  /// The size.
  package var zoom: Double
  /// The middle of what showed, across.
  package var x: Double
  /// The middle of what showed, down.
  package var y: Double

  /// Keeps a zoom.
  ///
  /// - Parameters:
  ///   - zoom: Its size.
  ///   - middle: The middle of what showed.
  package init(zoom: CGFloat, middle: CGPoint) {
    self.zoom = zoom
    x = middle.x
    y = middle.y
  }

  /// The middle of what showed.
  package var middle: CGPoint {
    CGPoint(x: x, y: y)
  }
}
