import SwiftUI

/// Stands what a side of full screen brings at the height of the thumb that brought it, inside the room it is given
/// (``FullScreenLayout/top(of:in:)``), by as much of it as shows (`cardFoot`).
struct ThumbPlace: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = subviews.map { $0.sizeThatFits(proposal).width }
      .max()
    return CGSize(width: width ?? .zero, height: proposal.replacingUnspecifiedDimensions().height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for subview in subviews {
      let place = subview.dimensions(in: ProposedViewSize(bounds.size))
      let size = CGSize(width: place.width, height: place.height)
      subview.place(
        at: CGPoint(x: bounds.minX, y: bounds.minY + FullScreenLayout.top(of: place[.cardFoot], in: bounds.height)),
        proposal: ProposedViewSize(size)
      )
    }
  }
}
