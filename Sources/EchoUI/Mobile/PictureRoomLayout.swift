import SwiftUI

/// The picture's room, laid out as ``PictureRoom`` says: the picture's card first, and after it the keys row while it
/// shows. The row stands across the room's foot at its own height, on top of Echo's own keyboard while one is up, or
/// at Fit where the picture is centred in the room, ``PictureRoom/gap`` under it, the two one block. At Fit the card
/// has the room above the row, so the row never covers the picture; at 100% it has the whole room, the row over its
/// foot, where the picture scrolls clear of it. The card's room is worked out from the row as it lays out, in the same
/// pass, so a row that comes or goes inside an animation moves the card in that one move.
struct PictureRoomLayout: Layout {
  /// Whether the picture fits its room, which then ends above the row; at 100% it scrolls in the whole room.
  let fits: Bool
  /// Whether the picture rests at Fit, where the row stands under it rather than at the room's foot: never once a zoom
  /// past Fit has the whole room. Fingers that zoom leave it as it was, so the row stays put under them.
  let rests: Bool
  /// The room as the window tells it, but for its size and the row's height, which are worked out here.
  let room: PictureRoom
  /// The shown display's shape; nil until it is known.
  let display: CGSize?

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    proposal.replacingUnspecifiedDimensions()
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let card = subviews.first else {
      return
    }
    let row = subviews.dropFirst().first
    let rowHeight = row?.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
    var laid = room
    laid.whole = bounds.size
    laid.row = rowHeight
    card.place(at: bounds.origin, proposal: ProposedViewSize(fits ? laid.fitting : laid.whole))
    let rise = fits && rests ? laid.rowRise(display: display ?? .zero) : .zero
    row?.place(
      at: CGPoint(x: bounds.minX, y: bounds.maxY - laid.keyboard - rise),
      anchor: .bottomLeading,
      proposal: ProposedViewSize(width: bounds.width, height: rowHeight)
    )
  }
}
