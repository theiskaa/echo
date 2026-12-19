import SwiftUI

/// Where Trackpad mode's pad is the picture itself though no rail stands beside it: in a room wider than tall with no
/// deck under the picture (``DeckRule``), as an iPad's or the open Duo's held sideways. There, as beside the rail, a
/// finger anywhere on the picture moves the pointer by its travel and a tap clicks at the pointer, the picture's outer
/// foot corner right-clicks, and the pad's lights follow the fingers on it. An upright room keeps the deck under its
/// picture, or none. It asks the room, never the device. Pure.
public enum PicturePad {
  /// Whether the picture is the pad.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - deck: Where the deck stands under the picture; nil where none does.
  /// - Returns: Whether it is.
  public static func holds(room: CGSize, deck: CGRect?) -> Bool {
    deck == nil && room.width > room.height
  }
}
