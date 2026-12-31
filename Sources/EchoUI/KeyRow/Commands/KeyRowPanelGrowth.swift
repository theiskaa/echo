import SwiftUI

/// The panel of the Mac's commands at a size of its own, about a point of it (``KeyRowPanelEntrance``).
struct KeyRowPanelGrowth: GeometryEffect {
  /// Its size, of its own.
  var scale: CGFloat
  /// The point that stays where it is.
  let anchor: UnitPoint

  var animatableData: CGFloat {
    get { scale }
    set { scale = newValue }
  }

  func effectValue(size: CGSize) -> ProjectionTransform {
    let point = CGPoint(x: anchor.x * size.width, y: anchor.y * size.height)
    return ProjectionTransform(
      CGAffineTransform(translationX: point.x, y: point.y)
        .scaledBy(x: scale, y: scale)
        .translatedBy(x: -point.x, y: -point.y)
    )
  }
}
