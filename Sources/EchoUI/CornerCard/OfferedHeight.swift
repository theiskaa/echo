import SwiftUI

/// Offers the view it holds one height, whatever its own room, and stands as tall as that view then is. A view that
/// chooses how it looks by the height it is offered would choose again in the room its first choice grew to.
struct OfferedHeight: Layout {
  /// The height it offers.
  let height: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width, height: height)) ?? .zero
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: height))
  }
}
