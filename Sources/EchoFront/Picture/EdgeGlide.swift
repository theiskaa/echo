import CoreGraphics

/// How the picture glides at 100% while the pointer rests near an edge of the part shown, so the rest of it can be
/// reached without a scroll: faster the deeper into that edge's band the pointer is, as the screen refreshes. The Mac's
/// picture view and the iPad's stage glide alike, each giving the part shown as a rect. Pure.
package struct EdgeGlide: Equatable, Sendable {
  // The picture glides while the pointer is within this of an edge of the part shown, in points, faster the deeper it
  // is, up to this speed in points a second at the edge itself.
  static let edge: CGFloat = 24
  static let fastest: CGFloat = 1200

  /// How deep into each edge's band the pointer is, on each axis from -1 at the low edge to 1 at the high one, and 0
  /// outside both bands.
  package let depth: CGVector

  /// No glide: the pointer is outside every band.
  package init() {
    depth = .zero
  }

  /// The glide for the pointer at a point over the part shown.
  ///
  /// - Parameters:
  ///   - point: Where the pointer is, in the view's coordinates.
  ///   - shown: The part of the picture shown, in the same coordinates.
  package init(pointer point: CGPoint, shown: CGRect) {
    depth = CGVector(
      dx: Self.depth(point.x, shown.minX, shown.maxX),
      dy: Self.depth(point.y, shown.minY, shown.maxY)
    )
  }

  /// Whether the picture glides.
  package var isGliding: Bool {
    depth != .zero
  }

  /// How far the part shown moves over a refresh: on each axis by the square of the depth, so it sets off gently.
  ///
  /// - Parameter seconds: The refresh's length.
  /// - Returns: The move, in points.
  package func offset(over seconds: CGFloat) -> CGVector {
    let step = seconds * Self.fastest
    return CGVector(dx: step * depth.dx * abs(depth.dx), dy: step * depth.dy * abs(depth.dy))
  }

  // How deep into the band at either end `value` is: -1 at the low edge, 1 at the high, 0 outside both bands.
  private static func depth(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
    if value > high - edge {
      return min(1, (value - (high - edge)) / edge)
    }
    if value < low + edge {
      return -min(1, (low + edge - value) / edge)
    }
    return 0
  }
}
