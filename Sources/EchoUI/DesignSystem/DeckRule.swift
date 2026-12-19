import SwiftUI

/// Where the trackpad stands in the picture's room: under the picture, as wide as it, its sides on the picture's sides,
/// from ``PictureRoom/gap`` under it to the room's foot, or with a keyboard up or the strip of typed text over the keys
/// row to ``PictureRoom/gap`` above the top of what stands there, so none of it runs on behind the keys row, the strip
/// or the keyboard. It is the pad itself, one surface, drawn while the person controls in Trackpad mode. It stands only
/// where the room has at least ``TouchLayout/deck`` under the picture: under an upright phone's picture, and an iPad
/// window's with that room to spare; never beside a picture, as on a phone held sideways, and never under one zoomed
/// past Fit, which has the whole room. A keyboard or the strip shortens it, as past Fit (``PadRoom``), and it goes only
/// where less than ``TouchLayout/contact`` of it is left, so the room laid out for a pad never stands empty. It asks
/// the room, never the device. Pure.
public enum DeckRule {
  /// The pad's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands at the room's foot past the keys row, the strip over it or a keyboard, as a
  ///     height in the room (``PictureRoom/cover``); nil while neither shows.
  /// - Returns: The frame; nil where the room under the picture is too small for a thumb, or what a cover leaves of it
  ///   for a fingertip.
  public static func frame(in room: CGSize, picture: CGRect, cover: CGFloat? = nil) -> CGRect? {
    let top = picture.maxY + PictureRoom.gap
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    guard room.height - top >= TouchLayout.deck, foot - top >= TouchLayout.contact else {
      return nil
    }
    return CGRect(x: picture.minX, y: top, width: picture.width, height: foot - top)
  }

  /// The pad as the picture's card draws it: where it stands, but while the person watches, only where Take Control
  /// stands on it, which the room decides once for the card and the keys row's place alike, so exactly one of the two
  /// holds Take Control. Where the decision has a pad that the card's room doesn't yet, it stands ``PictureRoom/gap``
  /// under the picture down to the room's foot.
  ///
  /// - Parameters:
  ///   - stands: Where the pad stands in the room (``frame(in:picture:cover:)``, ``PadRoom``); nil for nowhere.
  ///   - picture: Where the picture stands in the room.
  ///   - room: The picture's room.
  ///   - takes: While the person watches, whether Take Control stands on the pad, as ``PictureRoom/hasDeck(display:)``
  ///     says; nil while they control.
  /// - Returns: The frame; nil while no pad is drawn.
  public static func drawn(_ stands: CGRect?, picture: CGRect, in room: CGSize, takes: Bool?) -> CGRect? {
    guard let takes else {
      return stands
    }
    guard takes else {
      return nil
    }
    let top = picture.maxY + PictureRoom.gap
    return stands ?? CGRect(x: picture.minX, y: top, width: picture.width, height: max(.zero, room.height - top))
  }
}
