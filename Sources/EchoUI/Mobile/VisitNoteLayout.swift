import SwiftUI

/// A visit's note laid out as ``NoteStand`` says: the figure's room first, at its own height, and the words with all
/// that stands under them after it, both across the note's width. A change to what is under the words, coming inside
/// an animation, moves nothing above it.
struct VisitNoteLayout: Layout {
  /// The height of the room the note stands in.
  let room: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let widths = subviews.map { $0.sizeThatFits(.unspecified).width }
    let width = proposal.width ?? widths.max() ?? .zero
    return CGSize(width: width, height: stand(width: width, subviews: subviews).height)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let figure = subviews.first, let words = subviews.dropFirst().first else {
      return
    }
    let across = ProposedViewSize(width: bounds.width, height: nil)
    let stand = stand(width: bounds.width, subviews: subviews)
    let figureHeight = figure.sizeThatFits(across).height
    figure.place(at: CGPoint(x: bounds.midX, y: bounds.minY + stand.top), anchor: .top, proposal: across)
    words.place(at: CGPoint(x: bounds.midX, y: bounds.minY + stand.top + figureHeight), anchor: .top, proposal: across)
  }

  private func stand(width: CGFloat, subviews: Subviews) -> NoteStand {
    let across = ProposedViewSize(width: width, height: nil)
    let heights = subviews.map { $0.sizeThatFits(across).height }
    let words = heights.count > 1 ? heights[1] : .zero
    return NoteStand.place(room: room, figure: heights.first ?? .zero, words: words)
  }
}
