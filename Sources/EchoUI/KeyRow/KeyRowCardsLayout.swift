import SwiftUI

/// Stands the keys row's three cards a gap apart, the side ones named by ``SwiftUICore/View/keyRowCard(_:)``: together
/// on one line, centred, the middle offered the room the side cards leave; or, stacked, the middle on a line of its own
/// across the top, and the side cards at the two ends of the line under it. The same cards either way, so going from
/// one line to two moves them and makes none anew.
struct KeyRowCardsLayout: Layout {
  /// Which card a view is: the middle where it doesn't say.
  struct Which: LayoutValueKey {
    static let defaultValue = KeyRowGlassID.middle
  }

  /// Whether the middle stands on a line of its own (``KeyRowFit/Layout/stacked``).
  let stacked: Bool

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let height =
      subviews.map { $0.sizeThatFits(.unspecified).height }
      .reduce(.zero, max)
    let whole = proposal.replacingUnspecifiedDimensions()
    return CGSize(width: whole.width, height: stacked ? height * 2 + KeyRowLayout.cardGap : height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let left = subviews.first { $0[Which.self] == .left }
    let middle = subviews.first { $0[Which.self] == .middle }
    let right = subviews.first { $0[Which.self] == .right }
    if stacked {
      let line = ProposedViewSize(width: bounds.width, height: nil)
      middle?.place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top, proposal: line)
      left?.place(at: CGPoint(x: bounds.minX, y: bounds.maxY), anchor: .bottomLeading, proposal: .unspecified)
      right?.place(at: CGPoint(x: bounds.maxX, y: bounds.maxY), anchor: .bottomTrailing, proposal: .unspecified)
      return
    }
    let sides = [left, right]
      .compactMap { $0?.sizeThatFits(.unspecified).width }
    let taken = sides.reduce(CGFloat(subviews.count - 1) * KeyRowLayout.cardGap, +)
    let room = ProposedViewSize(width: max(bounds.width - taken, .zero), height: nil)
    let across = taken + (middle?.sizeThatFits(room).width ?? .zero)
    var x = bounds.midX - across / 2
    for (card, offer) in [(left, ProposedViewSize.unspecified), (middle, room), (right, .unspecified)] {
      guard let card else {
        continue
      }
      card.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: offer)
      x += card.sizeThatFits(offer).width + KeyRowLayout.cardGap
    }
  }
}

extension View {
  /// Names the view as one of the keys row's cards, for its glass and for where it stands (``KeyRowCardsLayout``).
  ///
  /// - Parameter card: Which card.
  /// - Returns: The view, named.
  func keyRowCard(_ card: KeyRowGlassID) -> some View {
    modifier(KeyRowGlassMark(id: card))
      .layoutValue(key: KeyRowCardsLayout.Which.self, value: card)
  }
}
