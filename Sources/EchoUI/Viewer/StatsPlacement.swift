import SwiftUI

/// Where the stats card stands on the picture: against its right side, inset from both sides, and as far down as
/// ``ViewerLayout/statsTop`` wherever it fits whole there with ``ViewerLayout/statsTrailing`` free below it, as on
/// every picture it ever fitted on. In a shorter picture it rises, never under the speaker in the same corner
/// (``ViewerLayout/statsHighest``), then its rows close up, each step
/// continuous, so the card never jumps as a window is resized, and the inset stays free below it. On iOS, where the
/// zoom's map stands in the picture's top corner, it never rises above where it stands: its rows close up at once, so
/// it never covers the map. The least room it asks for is its rows closed up with the inset above and below.
struct StatsPlacement: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let card = subviews.first else {
      return .zero
    }
    let width = proposal.width.map(Self.room)
    let least = card.sizeThatFits(ProposedViewSize(width: width, height: .zero))
    return CGSize(
      width: proposal.width ?? least.width + ViewerLayout.statsTrailing * 2,
      height: proposal.height ?? least.height + ViewerLayout.statsTrailing * 2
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
      at: CGPoint(x: bounds.maxX - ViewerLayout.statsTrailing, y: bounds.minY + stand.top),
      anchor: .topTrailing,
      proposal: ProposedViewSize(width: width, height: stand.height)
    )
  }

  /// How far down the card stands, and how tall it is, in a picture `height` points tall.
  ///
  /// - Parameters:
  ///   - ideal: The card's height with its rows whole.
  ///   - height: The picture's height.
  ///   - rises: Whether the card rises toward the picture's top in a shorter picture, as on the Mac.
  /// - Returns: Its top, from the picture's, and its height, both in points.
  static func stand(
    ideal: CGFloat,
    in height: CGFloat,
    rises: Bool = ViewerLayout.statsRise
  ) -> (top: CGFloat, height: CGFloat) {
    let inset = ViewerLayout.statsTrailing
    let highest = ViewerLayout.statsHighest
    let top = rises ? min(ViewerLayout.statsTop, max(highest, height - ideal - inset)) : ViewerLayout.statsTop
    return (top, min(ideal, max(.zero, height - top - inset)))
  }

  // The card's room across: the picture's width less an inset on each side.
  private static func room(_ width: CGFloat) -> CGFloat {
    max(.zero, width - ViewerLayout.statsTrailing * 2)
  }
}
