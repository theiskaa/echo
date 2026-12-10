import SwiftUI

/// The picture's room, laid out as ``PictureRoom`` says: the picture's card first, and after it the keys row while it
/// shows. The row stands across the room's foot at its own height, on top of Echo's own keyboard while one is up. At
/// Fit the card has the room above the row, so the row never covers the picture; at 100% it has the whole room, the
/// row over its foot, where the picture scrolls clear of it. The card's room is worked out from the row as it lays
/// out, in the same pass, so a row that comes or goes inside an animation moves the card in that one move.
struct PictureRoomLayout: Layout {
  /// Whether the picture fits its room, which then ends above the row; at 100% it scrolls in the whole room.
  let fits: Bool
  /// How far up from the room's foot Echo's own keyboard reaches.
  let keyboard: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    proposal.replacingUnspecifiedDimensions()
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let card = subviews.first else {
      return
    }
    let row = subviews.dropFirst().first
    let rowHeight = row?.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
    let room = PictureRoom(whole: bounds.size, row: rowHeight, keyboard: keyboard)
    card.place(at: bounds.origin, proposal: ProposedViewSize(fits ? room.fitting : room.whole))
    row?.place(
      at: CGPoint(x: bounds.minX, y: bounds.maxY - keyboard),
      anchor: .bottomLeading,
      proposal: ProposedViewSize(width: bounds.width, height: rowHeight)
    )
  }
}
