import SwiftUI

/// The room a card on the keys slides out in, whatever the card's own size, so of two that give way to each other there
/// neither moves the other. Each stands with its foot on the keys, but one taller than what is over that foot from the
/// room's top, down past it.
struct DrawerRoom: Layout {
  /// How tall the room is.
  let height: CGFloat
  /// How far down it the cards' foot is.
  let foot: CGFloat
  /// The side the cards stand at.
  var side = HorizontalAlignment.leading

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for card in subviews {
      let size = card.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
      let start = side == .trailing ? bounds.maxX - size.width : bounds.minX
      card.place(
        at: CGPoint(x: start, y: bounds.minY + max(foot - size.height, .zero)),
        proposal: ProposedViewSize(size)
      )
    }
  }
}
