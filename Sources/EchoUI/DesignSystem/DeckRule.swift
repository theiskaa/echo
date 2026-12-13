import SwiftUI

/// Where the trackpad stands in the picture's room: under the picture, as wide as it, its sides on the picture's sides,
/// from ``PictureRoom/gap`` under it to the room's foot, or with a keyboard up or the strip of typed text over the keys
/// row to ``PictureRoom/gap`` above the top of what stands there, so none of it runs on behind the keys row, the strip
/// or the keyboard. It is the pad itself, one surface, drawn while the person controls in Trackpad mode. It stands only
/// where what shows of it is at least ``TouchLayout/deck`` tall: under an upright phone's picture, and an iPad window's
/// with that room to spare; never beside a picture, as on a phone held sideways, and never under one zoomed past Fit,
/// which has the whole room. It asks the room, never the device. Pure.
public enum DeckRule {
  /// The pad's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands at the room's foot past the keys row, the strip over it or a keyboard, as a
  ///     height in the room (``PictureRoom/cover``); nil while neither shows.
  /// - Returns: The frame; nil where what shows of the room under the picture is too small for a thumb.
  public static func frame(in room: CGSize, picture: CGRect, cover: CGFloat? = nil) -> CGRect? {
    let top = picture.maxY + PictureRoom.gap
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    guard foot - top >= TouchLayout.deck else {
      return nil
    }
    return CGRect(x: picture.minX, y: top, width: picture.width, height: foot - top)
  }
}
