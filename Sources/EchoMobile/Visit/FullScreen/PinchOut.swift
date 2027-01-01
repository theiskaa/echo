import CoreGraphics
import EchoFront

/// A pinch that leaves full screen: the picture fills the glass as it begins, and the fingers ask for it well smaller
/// than that. One begun zoomed in only goes back to filling the glass. Pure.
nonisolated enum PinchOut {
  /// The share of what fills the glass the fingers must ask for less than: far enough in that fingers resting on the
  /// glass never do, near enough for one short pinch. Not measured.
  static let enough: CGFloat = 0.8
  /// How much smaller the picture shows once letting go leaves, as a share of what fills the glass: on an upright
  /// iPhone 17 Pro its top is then 52 points down, just under the camera. Chosen from a drawing.
  static let smaller: CGFloat = 0.12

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

  /// The zoom the picture shows at while the fingers ask for less than fills the glass: smaller with them from the
  /// first, and no smaller past where letting go leaves; one begun zoomed in, which never leaves, only fills it.
  ///
  /// - Parameters:
  ///   - from: The zoom it began at.
  ///   - asked: The zoom the fingers ask for.
  ///   - fit: The zoom that fills the glass.
  /// - Returns: The zoom shown.
  static func shown(from: CGFloat, asked: CGFloat, fit: CGFloat) -> CGFloat {
    guard !ZoomHint.pastFit(from, fit: fit), asked < fit else {
      return fit
    }
    return fit * (1 - smaller * min((1 - asked / fit) / (1 - enough), 1))
  }

  /// The zoom fingers ask for where the picture shows at `shown`, so a pinch that begins while it is on its way back
  /// to filling the glass goes on from there.
  ///
  /// - Parameters:
  ///   - shown: The zoom shown.
  ///   - fit: The zoom that fills the glass.
  /// - Returns: The zoom asked for.
  static func asked(shown: CGFloat, fit: CGFloat) -> CGFloat {
    guard shown < fit else {
      return shown
    }
    return fit * (1 - (1 - enough) * (1 - shown / fit) / smaller)
  }
}
