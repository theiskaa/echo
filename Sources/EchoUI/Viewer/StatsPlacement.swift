import SwiftUI

/// Where the stats card stands on the picture: against its right side, inset from both sides, and as far down as
/// ``ViewerLayout/statsTop``, clear of what stands above it, the speaker on a Mac and the zoom's map and the files card
/// on iOS. In a shorter picture it keeps its top and its rows close up, each step continuous, so the card never jumps
/// as a window is resized, and ``ViewerLayout/statsTrailing`` stays free below it. The least room it asks for is its
/// rows closed up with all of that above and below.
struct StatsPlacement: Layout {
  /// What stands at the right side from some way down; nil for nothing.
  var aside: StatsAside?

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let card = subviews.first else {
      return .zero
    }
    let width = proposal.width.map(Self.room)
    let least = card.sizeThatFits(ProposedViewSize(width: width, height: .zero))
    return CGSize(
      width: proposal.width ?? least.width + ViewerLayout.statsTrailing * 2,
      height: proposal.height ?? ViewerLayout.statsTop + least.height + ViewerLayout.statsTrailing
    )
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let card = subviews.first else {
      return
    }
    let width = Self.room(bounds.width)
    let ideal = card.sizeThatFits(ProposedViewSize(width: width, height: nil))
    let stand = Self.stand(ideal: ideal.height, in: bounds.height)
    card.place(
      at: CGPoint(
        x: bounds.maxX - ViewerLayout.statsTrailing - Self.inset(aside, foot: stand.top + stand.height),
        y: bounds.minY + stand.top
      ),
      anchor: .topTrailing,
      proposal: ProposedViewSize(width: width, height: stand.height)
    )
  }

  /// How far down the card stands, and how tall it is, in a picture `height` points tall.
  ///
  /// - Parameters:
  ///   - ideal: The card's height with its rows whole.
  ///   - height: The picture's height.
  /// - Returns: Its top, from the picture's, and its height, both in points.
  static func stand(ideal: CGFloat, in height: CGFloat) -> (top: CGFloat, height: CGFloat) {
    let top = ViewerLayout.statsTop
    return (top, min(ideal, max(.zero, height - top - ViewerLayout.statsTrailing)))
  }

  /// How far further in the card stands for what stands at the right side: past it where the card would come nearer to
  /// it than its own inset, else not at all.
  ///
  /// - Parameters:
  ///   - aside: What stands there; nil for nothing.
  ///   - foot: How far down the card reaches.
  /// - Returns: How far.
  static func inset(_ aside: StatsAside?, foot: CGFloat) -> CGFloat {
    guard let aside, foot + ViewerLayout.statsTrailing > aside.top else {
      return .zero
    }
    return aside.width
  }

  // The card's room across: the picture's width less an inset on each side.
  private static func room(_ width: CGFloat) -> CGFloat {
    max(.zero, width - ViewerLayout.statsTrailing * 2)
  }
}
