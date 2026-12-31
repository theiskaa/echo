import SwiftUI

/// Stands what a side of full screen brings at the height of the thumb that brought it, inside the room it is given
/// (``FullScreenLayout/top(of:in:over:)``), by as much of it as shows (`cardFoot`).
struct ThumbPlace: Layout {
  /// How much of the room's foot it stands over.
  var foot: CGFloat = 0

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = subviews.map { $0.sizeThatFits(proposal).width }
      .max()
    return CGSize(width: width ?? .zero, height: proposal.replacingUnspecifiedDimensions().height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let room = CGSize(width: bounds.width, height: max(.zero, bounds.height - foot))
    for subview in subviews {
      let place = subview.dimensions(in: ProposedViewSize(room))
      let size = CGSize(width: place.width, height: place.height)
      let top = FullScreenLayout.top(of: place[.cardFoot], in: bounds.height, over: foot)
      subview.place(
        at: CGPoint(x: bounds.minX, y: bounds.minY + top),
        proposal: ProposedViewSize(size)
      )
    }
  }
}
