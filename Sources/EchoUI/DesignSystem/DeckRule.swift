import CoreGraphics

/// Where the deck stands in the picture's room: the room under the picture, which is the trackpad while the person
/// controls in Trackpad mode, drawn as a quiet field so a thumb knows where to go. It spans the room's width from
/// ``PictureRoom/gap`` under the picture to the room's foot, where that is at least ``TouchLayout/deck`` tall: under an
/// upright phone's picture, and an iPad window's with that room to spare; never beside a picture, as on a phone held
/// sideways, and never under one zoomed past Fit, which has the whole room. It asks the room, never the device. Pure.
public enum DeckRule {
  /// The deck's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  /// - Returns: The frame; nil where the room under the picture is too small for a thumb.
  public static func frame(in room: CGSize, picture: CGRect) -> CGRect? {
    let top = picture.maxY + PictureRoom.gap
    let height = room.height - top
    guard height >= TouchLayout.deck else {
      return nil
    }
    return CGRect(x: .zero, y: top, width: room.width, height: height)
  }
}
