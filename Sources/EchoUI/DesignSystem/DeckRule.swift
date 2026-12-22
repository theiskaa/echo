import SwiftUI

/// Where the trackpad stands in the picture's room: under the picture, as wide as it, its sides on the picture's sides,
/// from ``PictureRoom/gap`` under it to the room's foot, or with a keyboard up or the strip of typed text over the keys
/// row to ``PictureRoom/gap`` above the top of what stands there, so none of it runs on behind the keys row, the strip
/// or the keyboard. It is the pad itself, one surface, drawn while the person controls in Trackpad mode. It stands only
/// where the room has at least ``TouchLayout/deck`` under the picture: under an upright phone's picture, and an iPad
/// window's with that room to spare; never beside a picture, as on a phone held sideways, and never under one zoomed
/// past Fit, which has all of it. A keyboard or the strip shortens it, as past Fit (``PadRoom``), and it goes only
/// where less than ``TouchLayout/contact`` of it is left, so the room laid out for a pad never stands empty. Under a
/// fold it has the whole width of the desk's half (``FoldHalves``). It asks the room, never the device. Pure.
public enum DeckRule {
  /// The pad's frame in the room.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands at the room's foot past the keys row, the strip over it or a keyboard, as a
  ///     height in the room (``PictureRoom/cover``); nil while neither shows.
  ///   - halves: The halves a fold across the room makes; nil for none.
  /// - Returns: The frame; nil where the room under the picture is too small for a thumb, or what a cover leaves of it
  ///   for a fingertip.
  public static func frame(
    in room: CGSize,
    picture: CGRect,
    cover: CGFloat? = nil,
    halves: FoldHalves? = nil
  ) -> CGRect? {
    let start = start(in: room, picture: picture, halves: halves)
    let top = start.minY
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    guard room.height - top >= TouchLayout.deck, foot - top >= TouchLayout.contact else {
      return nil
    }
    return CGRect(x: start.minX, y: top, width: start.width, height: foot - top)
  }

  /// The pad as the picture's card draws it: where it stands, but while the person watches, only where the page's one
  /// answer has it (``KeySlot/watchedPad``), so the card and the keys row's place never differ. Where the decision has
  /// a pad that the card's room doesn't yet, it stands ``PictureRoom/gap`` under the picture, or where the desk's half
  /// starts, down to the room's foot.
  ///
  /// - Parameters:
  ///   - stands: Where the pad stands in the room (``frame(in:picture:cover:halves:)``, ``PadRoom``); nil for nowhere.
  ///   - picture: Where the picture stands in the room.
  ///   - room: The picture's room.
  ///   - watched: While the person watches, whether the pad stands, as ``PictureRoom/hasDeck(display:)`` says; nil
  ///     while they control.
  ///   - halves: The halves a fold across the room makes; nil for none.
  /// - Returns: The frame; nil while no pad is drawn.
  public static func drawn(
    _ stands: CGRect?,
    picture: CGRect,
    in room: CGSize,
    watched: Bool?,
    halves: FoldHalves? = nil
  ) -> CGRect? {
    guard let watched else {
      return stands
    }
    guard watched else {
      return nil
    }
    let start = start(in: room, picture: picture, halves: halves)
    let height = max(.zero, room.height - start.minY)
    return stands ?? CGRect(x: start.minX, y: start.minY, width: start.width, height: height)
  }

  // The pad's top edge, as a frame with no height: ``PictureRoom/gap`` under the picture and as wide as it, or under a
  // fold where the desk's half has the pad start, across the room.
  private static func start(in room: CGSize, picture: CGRect, halves: FoldHalves?) -> CGRect {
    guard let halves else {
      return CGRect(x: picture.minX, y: picture.maxY + PictureRoom.gap, width: picture.width, height: .zero)
    }
    return CGRect(x: .zero, y: halves.desk, width: room.width, height: .zero)
  }
}
