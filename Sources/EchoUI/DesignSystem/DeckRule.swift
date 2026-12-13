import SwiftUI

/// Where the trackpad stands in the picture's room: under the picture, as wide as it, its sides on the picture's sides,
/// from ``PictureRoom/gap`` under it to the room's foot, or with a keyboard up to ``PictureRoom/gap`` above what stands
/// on it, so none of it runs on behind the keys row or the keyboard. It is the pad itself, one surface, drawn while the
/// person controls in Trackpad mode, and what the watching card stands on before. It stands only where what shows of it
/// is at least ``TouchLayout/deck`` tall: under an upright phone's picture, and an iPad window's with that room to
/// spare; never beside a picture, as on a phone held sideways, and never under one zoomed past Fit, which has the whole
/// room, nor while a zoom past Fit moves the picture, which has the whole room then too, wherever the window still lays
/// it out. It asks the room, never the device. Pure.
public enum DeckRule {
  /// The pad's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands on a keyboard at the room's foot, as a height in the room
  ///     (``PictureRoom/cover``); nil while no keyboard is up.
  ///   - zoomMoves: Whether a zoom past Fit moves the picture now, by fingers or as it settles.
  /// - Returns: The frame; nil where what shows of the room under the picture is too small for a thumb, or the picture
  ///   has it all.
  public static func frame(
    in room: CGSize,
    picture: CGRect,
    cover: CGFloat? = nil,
    zoomMoves: Bool = false
  ) -> CGRect? {
    guard !zoomMoves else {
      return nil
    }
    let top = picture.maxY + PictureRoom.gap
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    guard foot - top >= TouchLayout.deck else {
      return nil
    }
    return CGRect(x: picture.minX, y: top, width: picture.width, height: foot - top)
  }
}
