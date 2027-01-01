import SwiftUI

/// Stands what the sides of full screen bring at the height of the thumb that brought them, inside the room it is given
/// (``FullScreenLayout/top(of:in:over:)``), by as much of each as shows (`cardFoot`): all of them from one height, so
/// the two sides start level.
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
    let places = subviews.map { $0.dimensions(in: ProposedViewSize(room)) }
    let top = FullScreenLayout.top(of: places.map { $0[.cardFoot] }, in: bounds.height, over: foot)
    for (subview, place) in zip(subviews, places) {
      subview.place(
        at: CGPoint(x: bounds.minX, y: bounds.minY + top),
        proposal: ProposedViewSize(width: place.width, height: place.height)
      )
    }
  }
}
