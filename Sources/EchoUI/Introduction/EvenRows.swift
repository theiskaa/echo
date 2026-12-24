import SwiftUI

/// Words in the least width that takes as many rows as their room does, to a point, so the rows are of a length. After
/// them it takes what is as wide as their longest word, never seen, so it breaks none to make the rows even.
struct EvenRows: Layout {
  /// Whether they are; else they are as wide as they draw.
  var isOn = true

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let words = subviews.first else {
      return .zero
    }
    let longest = subviews.dropFirst().first?.sizeThatFits(.unspecified).width ?? 0
    return size(of: words, longest: longest, in: proposal.width)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
  }

  private func size(of words: LayoutSubview, longest: CGFloat, in width: CGFloat?) -> CGSize {
    func size(_ width: CGFloat?) -> CGSize {
      words.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }
    let whole = size(width)
    guard isOn, let width, width.isFinite else {
      return whole
    }
    var fits = width
    var short = max(width / 2, longest)
    while fits - short > 1 {
      let half = (fits + short) / 2
      if size(half).height > whole.height {
        short = half
      } else {
        fits = half
      }
    }
    return size(fits)
  }
}
