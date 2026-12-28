import SwiftUI

/// Words, and the same with each on a line of its own, which isn't drawn: asked how wide they would be, they say as
/// wide as the longest word, so ``ViewThatFits`` passes over a size at which one would break.
struct LongestWordLayout: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let words = subviews.first else {
      return .zero
    }
    let width = proposal.width ?? subviews.last?.sizeThatFits(.unspecified).width
    return words.sizeThatFits(ProposedViewSize(width: width, height: nil))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
  }
}
