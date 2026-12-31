import CoreGraphics
import EchoFront

/// A pinch that leaves full screen: the picture fills the glass as it begins, and the fingers ask for it well smaller
/// than that. One begun zoomed in only goes back to filling the glass. Pure.
nonisolated enum PinchOut {
  /// The share of what fills the glass the fingers must ask for less than: far enough in that fingers resting on the
  /// glass never do, near enough for one short pinch. Not measured.
  static let enough: CGFloat = 0.8

  /// Whether a pinch let go now leaves.
  ///
  /// - Parameters:
  ///   - from: The zoom it began at.
  ///   - asked: The zoom the fingers ask for.
  ///   - fit: The zoom that fills the glass.
  /// - Returns: Whether it does.
  static func leaves(from: CGFloat, asked: CGFloat, fit: CGFloat) -> Bool {
    !ZoomHint.pastFit(from, fit: fit) && asked < fit * enough
  }
}
