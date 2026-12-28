import SwiftUI

/// The stats' columns across the card: as wide as each other where each fits so, so they keep their places as their
/// digits change, else each as wide as it needs with what is left shared between them. Asked how wide they would be,
/// they say as wide as they need, so ``ViewThatFits`` passes over a size at which one would be cut.
struct StatsColumns: Layout {
  let gap: CGFloat

  /// The columns' widths.
  ///
  /// - Parameters:
  ///   - needs: What each needs.
  ///   - width: What they share, the gaps between them included.
  /// - Returns: The widths.
  func widths(_ needs: [CGFloat], in width: CGFloat) -> [CGFloat] {
    guard !needs.isEmpty else {
      return []
    }
    let count = CGFloat(needs.count)
    let room = width - gap * (count - 1)
    guard needs.contains(where: { $0 > room / count }) else {
      return needs.map { _ in room / count }
    }
    let left = max(.zero, room - needs.reduce(.zero, +)) / count
    return needs.map { $0 + left }
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let needs = needs(subviews)
    let whole = needs.reduce(.zero, +) + gap * CGFloat(max(.zero, needs.count - 1))
    let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? whole
    let heights = zip(subviews, widths(needs, in: width))
      .map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }
    return CGSize(width: width, height: heights.max() ?? .zero)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    var x = bounds.minX
    for (column, width) in zip(subviews, widths(needs(subviews), in: bounds.width)) {
      column.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: nil))
      x += width + gap
    }
  }

  private func needs(_ subviews: Subviews) -> [CGFloat] {
    subviews.map { $0.sizeThatFits(.unspecified).width }
  }
}
