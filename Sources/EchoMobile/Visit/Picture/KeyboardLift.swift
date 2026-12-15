import CoreGraphics
import EchoUI

/// How far the picture's card rises at Fit to stay clear of what the picture's room can't make way for
/// (``PictureRoom``): Echo's own keyboard, with the keys row on it, and the strip of typed text over the row. A picture
/// that fits whole between the room's top and the cover, as in a narrow window, rises to stand centred there. A taller
/// one rises at least until it meets the room's top, so no room above it stands empty while the cover hides its foot,
/// and further only for the place the person works at: a place the cover would hide raises the card just enough to show
/// it ``margin`` above the cover; a place the bar would hide lowers it again, as far; anywhere else the card stays
/// where it is, so it doesn't jump with every tap. Where the place can't be clear of both, the cover wins, the same on
/// every call, so the card never swings between the two. It never rises further than the picture's own bottom edge
/// needs. With nothing covering, as with the keys row alone, nothing lifts. Always in whole points, so the picture's
/// pixels stay on the screen's. Pure.
nonisolated enum KeyboardLift {
  /// How far above what covers the room, or below the bar, the place the person works at shows once the card moves it
  /// clear.
  static let margin = CaretRoom.margin

  /// How far the card rises now.
  ///
  /// - Parameters:
  ///   - lift: How far it rises now, in points.
  ///   - place: Where the person works, as a height in the picture's room with the card where it stands unlifted; nil
  ///     while there is none.
  ///   - cover: The top of what covers the room's foot, as a height in the room; nil while nothing covers it.
  ///   - top: The picture's top edge, as a height in the room, unlifted.
  ///   - bottom: The picture's bottom edge, as a height in the room, unlifted.
  /// - Returns: How far it rises, in points.
  static func lift(_ lift: CGFloat, place: CGFloat?, cover: CGFloat?, top: CGFloat, bottom: CGFloat) -> CGFloat {
    guard let cover else {
      return .zero
    }
    guard bottom - top > cover else {
      let centred = (top + bottom - cover) / 2
      return max(.zero, centred.rounded(.up))
    }
    let least = max(.zero, min(top, bottom - cover))
      .rounded(.down)
    let wanted = place.map { max($0 - cover + margin, min(lift, $0 - margin)) } ?? least
    let most = max(.zero, bottom - cover)
      .rounded(.down)
    return max(least, min(max(.zero, wanted.rounded(.up)), most))
  }
}
