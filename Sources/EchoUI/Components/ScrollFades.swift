import SwiftUI

/// How tall the fade is at the top and the foot of what scrolls: over no more than what lies past each edge, so its
/// first and its last line are whole once they are reached (``SwiftUI/View/fadingEdges(top:foot:past:)``).
struct ScrollFades: Equatable {
  /// At its top.
  var top: CGFloat = 0
  /// At its foot.
  var foot: CGFloat = 0

  /// None at either.
  init() {}

  /// The fades of what stands scrolled so.
  ///
  /// - Parameters:
  ///   - scroll: Where it stands.
  ///   - most: The tallest a fade is.
  ///   - slack: Room of its own at its top, which hides nothing.
  init(_ scroll: ScrollGeometry, most: CGFloat, slack: CGFloat = 0) {
    let shown = scroll.visibleRect
    top = min(max(0, shown.minY - slack), most)
    foot = min(max(0, scroll.contentSize.height - shown.maxY), most)
  }
}
