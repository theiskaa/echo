import SwiftUI

/// A clip at a view's top edge alone, while what it holds has risen: what rises past the top is cut there, as the
/// picture's card at the bar's foot, so it slides out of sight rather than under the bar's controls, and nothing is cut
/// at the sides or the foot, where a card's shadow falls. Unrisen, it cuts nothing.
struct TopEdgeClip: Shape {
  /// How far what it holds has risen, in points.
  var rise: CGFloat

  func path(in rect: CGRect) -> Path {
    let reach = rect.insetBy(dx: -rect.width, dy: -rect.height)
    guard rise > .zero else {
      return Path(reach)
    }
    return Path(CGRect(x: reach.minX, y: rect.minY, width: reach.width, height: reach.maxY - rect.minY))
  }
}
