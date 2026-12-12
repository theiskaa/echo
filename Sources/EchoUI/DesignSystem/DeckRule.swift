import SwiftUI

/// Where the deck stands in the picture's room: the room under the picture, which is the trackpad while the person
/// controls in Trackpad mode, drawn as a quiet field so a thumb knows where to go. It spans the room's width from
/// ``PictureRoom/gap`` under the picture to the room's foot, or with a keyboard up to ``PictureRoom/gap`` above what
/// stands on it, so none of it runs on behind the keys row or the keyboard. It stands only where what shows of it is
/// at least ``TouchLayout/deck`` tall: under an upright phone's picture, and an iPad window's with that room to spare;
/// never beside a picture, as on a phone held sideways, and never under one zoomed past Fit, which has the whole
/// room. It asks the room, never the device. Pure.
public enum DeckRule {
  /// The deck's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands on a keyboard at the room's foot, as a height in the room
  ///     (``PictureRoom/cover``); nil while no keyboard is up.
  /// - Returns: The frame; nil where what shows of the room under the picture is too small for a thumb.
  public static func frame(in room: CGSize, picture: CGRect, cover: CGFloat? = nil) -> CGRect? {
    let top = picture.maxY + PictureRoom.gap
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    guard foot - top >= TouchLayout.deck else {
      return nil
    }
    return CGRect(x: .zero, y: top, width: room.width, height: foot - top)
  }

  /// The pad drawn on the deck: the deck less ``TouchLayout/padInset`` at each side, as the surface draws it.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands on a keyboard at the room's foot, as a height in the room; nil while no
  ///     keyboard is up.
  /// - Returns: The pad's frame in the room; nil where there is no deck.
  public static func pad(in room: CGSize, picture: CGRect, cover: CGFloat? = nil) -> CGRect? {
    frame(in: room, picture: picture, cover: cover)?
      .insetBy(dx: TouchLayout.padInset, dy: .zero)
  }
}
