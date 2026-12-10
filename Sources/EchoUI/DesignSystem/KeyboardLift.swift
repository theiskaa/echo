import SwiftUI

/// How far the picture's card rises at Fit so the place the person works at stays clear of what the picture's room
/// can't make way for (``PictureRoom``): Echo's own keyboard, with the keys row on it. A place the cover would hide
/// raises the card just enough to show it ``margin`` above the cover; a place the bar would hide lowers it again, as
/// far; anywhere else the card stays where it is, so it doesn't jump with every tap. It never rises further than the
/// picture's own bottom edge needs, and in whole points, so the picture's pixels stay on the screen's. Without a
/// place, or with nothing covering, as with the keys row alone, nothing lifts. Pure.
public enum KeyboardLift {
  /// How far above what covers the room, or below the bar, the place the person works at shows once the card moves it
  /// clear.
  public static let margin: CGFloat = 16

  /// How far the card rises now.
  ///
  /// - Parameters:
  ///   - lift: How far it rises now, in points.
  ///   - place: Where the person works, as a height in the picture's room with the card where it stands unlifted; nil
  ///     while there is none.
  ///   - cover: The top of what covers the room's foot, as a height in the room; nil while nothing covers it.
  ///   - bottom: The picture's bottom edge, as a height in the room, unlifted.
  /// - Returns: How far it rises, in points.
  public static func lift(_ lift: CGFloat, place: CGFloat?, cover: CGFloat?, bottom: CGFloat) -> CGFloat {
    guard let place, let cover else {
      return .zero
    }
    let shown = place - lift
    var wanted = lift
    if shown > cover - margin {
      wanted = place - cover + margin
    } else if shown < margin {
      wanted = place - margin
    }
    let most = max(.zero, bottom - cover)
      .rounded(.down)
    return min(max(.zero, wanted.rounded(.up)), most)
  }
}
