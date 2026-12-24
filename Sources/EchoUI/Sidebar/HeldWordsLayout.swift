import SwiftUI

/// A line of words drawn in less room than it is given while the sidebar moves
/// (``SidebarSlide/wordsHold(leading:)``), but as large as it is at rest: what stands beside it is laid out from the
/// first for where the sidebar comes to rest, whatever the words drop meanwhile.
struct HeldWordsLayout: Layout {
  /// How much of its room the words leave free.
  let hold: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    subviews.first?.sizeThatFits(proposal) ?? .zero
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(
      at: CGPoint(x: bounds.minX, y: bounds.midY),
      anchor: .leading,
      proposal: ProposedViewSize(width: proposal.width.map { max(0, $0 - hold) }, height: proposal.height)
    )
  }
}

#if DEBUG
  #Preview("Held back, and whole at rest") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      ForEach([CGFloat(60), 0], id: \.self) { hold in
        HeldWordsLayout(hold: hold) {
          HeaderTitle(header: PreviewStates.headerOnStage, dropsState: true)
        }
        .frame(width: 160, alignment: .leading)
      }
    }
    .sampleOver(Colors.card)
  }
#endif
