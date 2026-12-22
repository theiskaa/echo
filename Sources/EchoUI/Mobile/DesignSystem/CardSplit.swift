import SwiftUI

/// Where the picture's card stands in the room it is given, and where the trackpad stands under it, before what the
/// person watching or controlling makes of the pad (``DeckRule/drawn(_:picture:in:watched:halves:)``). Zoomed past Fit
/// with the pad kept, the room is split as ``PadRoom`` says. Past Fit with no pad, the picture has all of the card's
/// room, above the keys row, where the stage stands it as fingers zoom, so letting go moves nothing; between the rails,
/// once a zoom rests past Fit, it has the whole room too. At Fit the picture stands where ``PictureRoom`` fits it, at
/// the room's top where it stands there, else with the keys row as one block in the room's middle; and the pad where
/// ``DeckRule`` stands it under the picture risen clear of a keyboard. Where a fold runs across the room, the picture
/// never leaves the half above it (``FoldHalves``). Pure.
struct CardSplit: Equatable, Sendable {
  /// The picture's frame in the card's room, before it rises clear of a keyboard.
  var picture: CGRect
  /// Where the pad stands in the card's room; nil where none does.
  var pad: CGRect?
  /// The halves a fold across the room makes; nil for none.
  var halves: FoldHalves?

  /// The split of a card's room.
  ///
  /// - Parameters:
  ///   - size: The card's room, as it measures.
  ///   - room: The picture's room as the window tells it.
  ///   - besideRail: Whether the picture stands beside the rail.
  ///   - state: The picture's shape, zoom and lift; nil while no visit is under way.
  /// - Returns: The split.
  static func card(
    _ size: CGSize,
    room: PictureRoom,
    besideRail: Bool,
    state: MobilePictureState?
  ) -> CardSplit {
    let halves = room.card(size).halves
    if let zoomed = state?.zoomedPad,
      let split = PadRoom.split(
        in: size,
        display: zoomed.display,
        zoom: zoomed.zoom,
        cover: room.cover,
        halves: halves
      )
    {
      return CardSplit(picture: split.picture, pad: split.pad, halves: halves)
    }
    let frame = fitted(size, room: room, besideRail: besideRail, state: state)
    let lifted = frame.offsetBy(dx: .zero, dy: -(state?.lift ?? .zero))
    let pad = DeckRule.frame(in: size, picture: lifted, cover: room.cover, halves: halves)
    return CardSplit(picture: frame, pad: pad, halves: halves)
  }

  /// The pad as the card draws it, under the picture risen clear of a keyboard
  /// (``DeckRule/drawn(_:picture:in:watched:halves:)``).
  ///
  /// - Parameters:
  ///   - size: The card's room, as it measures.
  ///   - lift: How far the picture has risen.
  ///   - watched: While the person watches, whether the pad stands; nil while they control.
  /// - Returns: The pad; nil while none is drawn.
  func drawnPad(in size: CGSize, lift: CGFloat, watched: Bool?) -> CGRect? {
    let lifted = picture.offsetBy(dx: .zero, dy: -lift)
    return DeckRule.drawn(pad, picture: lifted, in: size, watched: watched, halves: halves)
  }

  // Where the picture stands in a card's room at `size`: across all of it, or all above a fold, past Fit, and beside
  // the rail once a zoom rests past Fit; at its top where a deck stands under it, a keyboard leaves no room or the rail
  // stands beside it; else with the keys row as one block in the room's middle.
  private static func fitted(
    _ size: CGSize,
    room: PictureRoom,
    besideRail: Bool,
    state: MobilePictureState?
  ) -> CGRect {
    let here = room.card(size)
    guard state?.chrome.scale != .actual, !(besideRail && state?.restsZoomed == true) else {
      return CGRect(origin: .zero, size: here.screen)
    }
    let display = state?.shape ?? .zero
    guard here.standsAtTop(display: display) else {
      return here.fitted(display: display)
    }
    return PictureFit.frame(display: display, in: here.screen, top: true)
  }
}
