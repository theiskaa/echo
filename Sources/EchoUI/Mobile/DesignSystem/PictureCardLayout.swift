import SwiftUI

/// Where the picture's card stands its picture and the pad under it in the room it has, and what the pad then says:
/// worked out once for a draw, by the card in the room it measures and by the page (``VisitLayout``) in the room it
/// gives the card. Pure.
struct PictureCardLayout: Equatable, Sendable {
  /// The card's room.
  let size: CGSize
  /// The picture's frame in it, before it rises clear of a keyboard.
  let picture: CGRect
  /// The room under the picture where a pad stands or would, in Trackpad mode or not; nil where there is none.
  let deck: CGRect?
  /// The pad under the picture, while the room is a trackpad; nil where none is drawn.
  let pad: CGRect?
  /// Whether the picture is the pad itself: beside the rail, and in a trackpad room held sideways with no deck under
  /// the picture (``PicturePad``), where its corner stands on its outer edge.
  let padOnPicture: Bool
  /// Which of the visit's cards stand on the pad.
  let held: PadCards
  /// Whether the pad says which Mac is looked for.
  let searches: Bool
  /// The stats on the pad; nil while none show there.
  let stats: PadStatsState?
  /// What the visit says on the pad; nil for nothing. A tip about the keys waits while the pad says no key goes.
  let note: NoteCardState?
  /// Whether a files card shows on the pad.
  let files: Bool

  /// Works the card out.
  ///
  /// - Parameters:
  ///   - size: The card's room.
  ///   - room: The picture's room as the window tells it.
  ///   - besideRail: Whether the picture stands beside the rail.
  ///   - watched: While the person watches, whether the pad stands; nil while they control.
  ///   - state: The picture and what shows with it; nil while no visit is under way.
  ///   - tip: The tip about the keys; nil for none.
  ///   - typeSize: The text's size.
  init(
    size: CGSize,
    room: PictureRoom,
    besideRail: Bool,
    watched: Bool?,
    state: MobilePictureState?,
    tip: KeyRowTip?,
    at typeSize: DynamicTypeSize
  ) {
    let isTrackpad = state?.trackpadRoom == true
    let split = CardSplit.card(size, room: room, besideRail: besideRail, state: state)
    self.size = size
    picture = split.picture
    deck = split.drawnPad(in: size, lift: state?.lift ?? .zero, watched: watched)
    pad = isTrackpad ? deck : nil
    padOnPicture = besideRail || isTrackpad && PicturePad.holds(room: size, deck: split.pad)
    held = PadCards.on(pad, state: state, at: typeSize)
    searches = held.search && state?.search != nil
    stats = held.stats && !held.statsAway ? state?.chrome.padStats : nil
    note = held.notes && !searches ? state?.noteCard(tip: tip) : nil
    files = held.files && state?.chrome.transfer != nil
  }
}
