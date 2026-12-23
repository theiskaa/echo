import SwiftUI

/// Words in the least width that takes as many rows as their room does, to a point, so the rows are of a length.
struct EvenRows: Layout {
  /// Whether they are; else they are as wide as they draw.
  var isOn = true

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    subviews.first.map { size(of: $0, in: proposal.width) } ?? .zero
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
  }

  private func size(of words: LayoutSubview, in width: CGFloat?) -> CGSize {
    func size(_ width: CGFloat?) -> CGSize {
      words.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }
    let whole = size(width)
    guard isOn, let width, width.isFinite else {
      return whole
    }
    var fits = width
    var short = width / 2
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
