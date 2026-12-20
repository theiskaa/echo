import SwiftUI

/// Where the files card stands on the picture on iOS, and the room it has there, clear of what else stands on the
/// picture: in the bottom corner the pad's corner leaves free (``CornerCardLayout/side(padOnPicture:leftHanded:)``),
/// no wider than the picture less its insets and, where the picture is the pad, its corner, or where that leaves it
/// too narrow, over the pad's corner, across the picture; and no taller than the picture less what covers its foot
/// and its top, and the speaker over it, or the stats where they stand over that corner. Where the stats leave too
/// little room under them, it stands at the picture's top left instead, above the stats and clear of the speaker. In a
/// narrow room its buttons go under its words, and a card too tall for its room shows its words shorter
/// (``CornerCardCorner``). Pure.
struct CornerCardPlacement: Equatable {
  /// The side it stands at.
  var side: HorizontalEdge
  /// Whether it stands at the picture's top rather than its foot.
  var atTop: Bool
  /// How far it stands over its corner's inset: over the pad's corner, where it would be too narrow beside it.
  var raise: CGFloat = .zero
  /// The room it has: as wide as it may spread, as tall as it may stand, from the corner's insets.
  var room: CGSize

  /// How the card fits its room with its text at `size`: its buttons beside its words, or under them where the room is
  /// too narrow for both or the text is at an accessibility size, so the words have the card's whole width.
  func fit(at size: DynamicTypeSize) -> CornerCardFit {
    room.width < CornerCardLayout.besideWidth || size.isAccessibilitySize ? .stacked : .whole
  }

  /// Where the card stands on a picture.
  ///
  /// - Parameters:
  ///   - picture: The picture's size as it shows.
  ///   - foot: How much of the picture's foot something over it covers, as a keyboard does.
  ///   - head: How much of the picture's top something over it covers, as the bar does.
  ///   - padOnPicture: Whether the picture is the pad, as beside the rail (``PicturePad``).
  ///   - leftHanded: Whether the pad's corner stands on its left.
  ///   - padCorner: Whether the pad's corner shows, on the picture where it is the pad.
  ///   - stats: Where the stats stand on the picture, as they were measured; nil while none show.
  /// - Returns: The place.
  static func place(
    picture: CGSize,
    foot: CGFloat = .zero,
    head: CGFloat = .zero,
    padOnPicture: Bool = false,
    leftHanded: Bool = false,
    padCorner: Bool = false,
    stats: CGRect? = nil
  ) -> CornerCardPlacement {
    let side = CornerCardLayout.side(padOnPicture: padOnPicture, leftHanded: leftHanded)
    let inset = CornerCardLayout.inset
    let room = picture.width - inset * 2
    let corner = padOnPicture && padCorner ? TouchLayout.padCornerPlace.width + inset : .zero
    let beside = min(CornerCardLayout.width, room - corner)
    let over = corner > .zero && beside < CornerCardLayout.leastWidth
    let raise = over ? TouchLayout.padCornerPlace.height + inset : .zero
    let width = max(.zero, over ? min(CornerCardLayout.width, room) : beside)
    let across = side == .leading ? inset...(inset + width) : (picture.width - inset - width)...(picture.width - inset)
    let under = stats.flatMap { stats in
      across.overlaps(stats.minX...stats.maxX) ? stats : nil
    }
    let foot = picture.height - foot - inset - raise
    guard let under else {
      let height = max(.zero, foot - head - ViewerLayout.soundFoot)
      return CornerCardPlacement(side: side, atTop: false, raise: raise, room: CGSize(width: width, height: height))
    }
    let below = foot - under.maxY - CornerCardLayout.noteGap
    guard below < CornerCardLayout.leastHeight else {
      return CornerCardPlacement(side: side, atTop: false, raise: raise, room: CGSize(width: width, height: below))
    }
    let top = CGSize(
      width: max(.zero, min(CornerCardLayout.width, room - ViewerLayout.soundReach)),
      height: max(.zero, under.minY - head - inset - CornerCardLayout.noteGap)
    )
    return CornerCardPlacement(side: .leading, atTop: true, room: top)
  }
}
