import SwiftUI

/// The typing row's words in their field (``TypingField``): as tall as their lines at the width they are given, up to
/// the most lines' height, which the second view, a hidden line of that many lines in the words' type, measures; past
/// it, their last lines, standing on the field's foot with their start above its top, or, ``lowered``, earlier ones.
/// Both are measured in the one pass that places them, so a width the field passes through on its way never leaves it
/// another height.
struct TypingWordsLayout: Layout {
  /// How far under the field's foot the words end (``TypingRowLayout/lowered(_:in:caret:line:)``).
  var lowered: CGFloat = 0

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let words = subviews.first else {
      return .zero
    }
    let size = words.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    return CGSize(width: proposal.width ?? size.width, height: min(size.height, most(subviews)))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let words = subviews.first else {
      return
    }
    let height = words.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
    words.place(
      at: CGPoint(x: bounds.minX, y: bounds.maxY + lowered),
      anchor: .bottomLeading,
      proposal: ProposedViewSize(width: bounds.width, height: height)
    )
    for ruler in subviews.dropFirst() {
      ruler.place(at: CGPoint(x: bounds.minX, y: bounds.maxY), anchor: .bottomLeading, proposal: .unspecified)
    }
  }

  // The most lines' height, as the ruler after the words measures it; no limit without one.
  private func most(_ subviews: Subviews) -> CGFloat {
    subviews.dropFirst()
      .first?
      .sizeThatFits(.unspecified)
      .height ?? .infinity
  }
}
