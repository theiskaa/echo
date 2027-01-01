import SwiftUI

/// Views side by side, each as wide as the widest of them needs, or where they fill their room, sharing all of it.
/// Asked what it would like, it says the first, so `ViewThatFits` takes it only where each of them has its room.
struct EqualWidths: Layout {
  let spacing: CGFloat
  /// The least they are wide together where they don't fill their room.
  let least: CGFloat
  /// Whether they share all the room there is.
  let fills: Bool

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = width(of: subviews, in: proposal.width)
    let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
    let count = CGFloat(subviews.count)
    return CGSize(width: width * count + spacing * max(count - 1, 0), height: heights.max() ?? 0)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let width = width(of: subviews, in: bounds.width)
    for (index, view) in subviews.enumerated() {
      let x = bounds.minX + (width + spacing) * CGFloat(index)
      view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
    }
  }

  private func width(of subviews: Subviews, in room: CGFloat?) -> CGFloat {
    let count = CGFloat(max(subviews.count, 1))
    let share = { (whole: CGFloat) in max((whole - spacing * (count - 1)) / count, 0) }
    let words = subviews.map { $0.sizeThatFits(.unspecified).width }
    let widest = max(words.max() ?? 0, fills ? 0 : share(least))
    guard let room, room.isFinite else {
      return widest
    }
    return fills ? share(room) : min(widest, share(room))
  }
}

#if DEBUG
  #Preview("Filling their room, and as wide as the widest") {
    VStack(alignment: .leading, spacing: Spacing.m) {
      ForEach([true, false], id: \.self) { fills in
        EqualWidths(spacing: Spacing.s, least: ControlLayout.pageButtonMinWidth, fills: fills) {
          Button(PreviewStates.openWord) {}
            .buttonStyle(.capsule(.primary, .page, fills: true))
          Button(PreviewStates.bringWord) {}
            .buttonStyle(.capsule(.secondary, .page, fills: true))
        }
      }
    }
    .padding()
    .frame(width: PreviewStates.formWidth)
    .background(Colors.card)
  }
#endif
