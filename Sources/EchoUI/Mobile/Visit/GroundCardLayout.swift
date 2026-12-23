import SwiftUI

/// The cards on the page's ground (``GroundCards``), laid out in the picture's whole room where ``GroundCardPlace``
/// stands them, so the files card slides from one place to another as its look there cross-fades.
struct GroundCardLayout: Layout {
  let place: GroundCardPlace

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    proposal.replacingUnspecifiedDimensions()
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let card = subviews.first else {
      return
    }
    let width = place.width(natural: card.sizeThatFits(.unspecified).width)
    card.place(
      at: CGPoint(x: bounds.minX + place.corner.x, y: bounds.minY + place.corner.y),
      anchor: place.anchor,
      proposal: ProposedViewSize(width: width, height: place.frame.height)
    )
  }
}
