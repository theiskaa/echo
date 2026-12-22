import SwiftUI

/// Where a Mac's page stands in the Mac's card: its top at one height for every Mac, so the drawing, the name and the
/// button stay where they are as the person goes down the list, and what differs comes and goes under the button.
struct MacPageStand: Layout {
  /// The page's top, whose least is also its inset at its sides: where a page with all it may hold stands lifted a
  /// little above the middle, or in a card too low for that, near the card's top, so its button stays in sight.
  ///
  /// - Parameter height: The card's height.
  /// - Returns: The top, as a height in the card.
  static func top(in height: CGFloat) -> CGFloat {
    let centred = (height - MainLayout.pageLift - MainLayout.pageHeight) / 2
    return max(MainLayout.pageTop, centred.rounded())
  }

  // The card's room, and where none is said, as a card too low for the page asks before it scrolls it, the page's own
  // height with its inset.
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let inset = MainLayout.pageTop * 2
    let page = subviews.first?.sizeThatFits(Self.room(in: proposal.width)) ?? .zero
    return proposal.replacingUnspecifiedDimensions(
      by: CGSize(width: page.width + inset, height: page.height + inset)
    )
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?
      .place(
        at: CGPoint(x: bounds.midX, y: bounds.minY + Self.top(in: bounds.height)),
        anchor: .top,
        proposal: Self.room(in: bounds.width)
      )
  }

  // What the page is offered in a card `width` wide: the width within its inset, and as much height as it asks.
  private static func room(in width: CGFloat?) -> ProposedViewSize {
    ProposedViewSize(width: width.map { max(0, $0 - MainLayout.pageTop * 2) }, height: nil)
  }
}

#if DEBUG
  #Preview("A page with every fact and one with none") {
    HStack(spacing: Spacing.m) {
      ForEach([PreviewStates.sharingPage, PreviewStates.notSharingPage], id: \.id) { page in
        MacPage(page: page) { _ in }
          .background(Colors.card)
      }
    }
    .frame(width: PreviewStates.mainSize.width, height: PreviewStates.mainSize.height)
  }
#endif
