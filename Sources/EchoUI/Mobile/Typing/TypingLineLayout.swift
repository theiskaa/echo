import SwiftUI

/// The typing row's words in their field (``TypingField``) with the room above and below them that centres one line in
/// the field's single line (``TypingRowLayout/textPadding(text:)``), by a hidden line in the words' type after them.
/// It is measured in the one pass that places them, so the strip has its height as it comes and the picture's room
/// opens for it in one move.
struct TypingLineLayout: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let words = subviews.first else {
      return .zero
    }
    let size = words.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    return CGSize(width: size.width, height: size.height + padding(subviews) * 2)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let within = bounds.insetBy(dx: .zero, dy: padding(subviews))
    for view in subviews {
      view.place(at: within.origin, proposal: ProposedViewSize(within.size))
    }
  }

  // Above and below the words, by the height of the line after them; none without one.
  private func padding(_ subviews: Subviews) -> CGFloat {
    subviews.dropFirst()
      .first
      .map { TypingRowLayout.textPadding(text: $0.sizeThatFits(.unspecified).height) } ?? .zero
  }
}
