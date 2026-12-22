import SwiftUI

/// Where the picture's card stands in the room it is given, and where the trackpad stands under it, before what the
/// person watching or controlling makes of the pad (``DeckRule/drawn(_:picture:in:watched:)``). Zoomed past Fit with
/// the pad kept, the room is split as ``PadRoom`` says. Past Fit with no pad, the picture has the whole room, the keys
/// row over its foot, where the stage stands it as fingers zoom, so letting go moves nothing; beside the rail, once a
/// zoom rests past Fit, the whole room runs to the screen's edge. At Fit the picture stands where ``PictureRoom`` fits
/// it, at the room's top where it stands there, else with the keys row as one block in the room's middle; and the pad
/// where ``DeckRule`` stands it under the picture risen clear of a keyboard. Pure.
struct CardSplit: Equatable, Sendable {
  /// The picture's frame in the card's room, before it rises clear of a keyboard.
  var picture: CGRect
  /// Where the pad stands in the card's room; nil where none does.
  var pad: CGRect?

  /// The split of a card's room.
  ///
  /// - Parameters:
  ///   - size: The card's room, as it measures.
  ///   - room: The picture's room as the window tells it.
  ///   - fits: Whether the picture fits its room, which then ends above the keys row.
  ///   - besideRail: Whether the picture stands beside the rail.
  ///   - state: The picture's shape, zoom and lift; nil while no visit is under way.
  /// - Returns: The split.
  static func card(
    _ size: CGSize,
    room: PictureRoom,
    fits: Bool,
    besideRail: Bool,
    state: MobilePictureState?
  ) -> CardSplit {
    if let zoomed = state?.zoomedPad,
      let split = PadRoom.split(in: size, display: zoomed.display, zoom: zoomed.zoom, cover: room.cover)
    {
      return CardSplit(picture: split.picture, pad: split.pad)
    }
    let frame = fitted(size, room: room, fits: fits, besideRail: besideRail, state: state)
    let lifted = frame.offsetBy(dx: .zero, dy: -(state?.lift ?? .zero))
    return CardSplit(picture: frame, pad: DeckRule.frame(in: size, picture: lifted, cover: room.cover))
  }

  /// The pad as the card draws it, under the picture risen clear of a keyboard
  /// (``DeckRule/drawn(_:picture:in:watched:)``).
  ///
  /// - Parameters:
  ///   - size: The card's room, as it measures.
  ///   - lift: How far the picture has risen.
  ///   - watched: While the person watches, whether the pad stands; nil while they control.
  /// - Returns: The pad; nil while none is drawn.
  func drawnPad(in size: CGSize, lift: CGFloat, watched: Bool?) -> CGRect? {
    DeckRule.drawn(pad, picture: picture.offsetBy(dx: .zero, dy: -lift), in: size, watched: watched)
  }

  // Where the picture stands in a card's room at `size`: across the whole room past Fit, and beside the rail once a
  // zoom rests past Fit; at its top where a deck stands under it, a keyboard leaves no room or the rail stands beside
  // it; else with the keys row as one block in the room's middle.
  private static func fitted(
    _ size: CGSize,
    room: PictureRoom,
    fits: Bool,
    besideRail: Bool,
    state: MobilePictureState?
  ) -> CGRect {
    guard fits, !(besideRail && state?.restsZoomed == true) else {
      return CGRect(origin: .zero, size: size)
    }
    let display = state?.shape ?? .zero
    let here = room.card(size, fits: fits)
    guard here.standsAtTop(display: display) else {
      return here.fitted(display: display)
    }
    return PictureFit.frame(display: display, in: size, top: true)
  }
}
