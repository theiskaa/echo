import SwiftUI

/// The sizes of what fingers on the Mac's picture show. Only iOS draws them, so each is iOS's alone, and none depends
/// on the window's size: they are marks under a finger, the same on a phone.
public enum TouchLayout {
  /// The pointer Trackpad mode draws: its symbol's size, the Mac's pointer at a size a person reads at arm's length.
  public static let cursor: CGFloat = 22
  /// The light edge round the drawn pointer, as round the Mac's own, so it shows on dark and light pictures alike.
  public static let cursorEdge: CGFloat = 1.5
  /// The ring a tap shows where it landed: a fingertip's width.
  public static let ring: CGFloat = 44
  /// The ring's line.
  public static let ringLine: CGFloat = 2.5
  /// How small a tap's ring starts, of its size, as it grows out from under the finger.
  public static let ringFrom: CGFloat = 0.6
  /// The least a finger's target is across and down, as Apple's guidelines ask, for a button in words on the room.
  public static let target: CGFloat = 44
  /// The least height of the deck under the picture: room for a thumb's stroke across a few of the Mac's buttons.
  /// Unmeasured: under an upright phone's picture there is about 400.
  public static let deck: CGFloat = 160
}
