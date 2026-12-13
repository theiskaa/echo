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
  /// The least height of the deck under the picture: room for a thumb's stroke across a few of the Mac's buttons.
  /// Unmeasured: under an upright phone's picture there is about 400.
  public static let deck: CGFloat = 160
  /// The trackpad's corner: the picture's, so the two read as one pair, edge over edge.
  static let padCorner = MainLayout.screenRadius
  /// How thick the pad's lit top edge is.
  static let padHighlight: CGFloat = 1
  /// The soft shade inside the pad's top edge, as a surface set a little into the page: how far it spreads and falls.
  static let padShade: CGFloat = 3
  static let padShadeDrop: CGFloat = 1
  /// How far the pad sinks under a tap to click, of its size, and how long the dip and its return take.
  static let padPress: CGFloat = 0.985
  static let padPressIn = 0.06
  static let padPressOut = 0.18
  /// How much more the dip shows as a fade than as a size, where Reduce Motion has it fade: to 85% at its deepest.
  static let padPressFade: CGFloat = 10
  /// How strong the tap a tap to click gives is, of a light impact's: a touch under the hold's, which presses a button
  /// down and keeps it.
  public static let tapFeel: CGFloat = 0.7
  /// The pad's corner whose tap right-clicks, as a MacBook's: a thumb's tap and a little more, so it steals no click
  /// meant for the pad. Unmeasured: checked on a device before it is called right.
  public static let padCornerPlace = CGSize(width: 64, height: 56)
  /// How wide the strip along the pad's side is, where a stroke that starts scrolls: a thumb's edge. Unmeasured.
  public static let padStrip: CGFloat = 36
  /// How far the strip's drawn line stands in from its outer edge, and how wide the line is: a capsule of the strip's
  /// middle, standing off the pad's side and the corner above it.
  static let padStripInset: CGFloat = 8
  static let padStripLine: CGFloat = 10
  /// The chevrons at the strip's ends, which say it scrolls: their size.
  static let padStripChevron: CGFloat = 9
  /// How much the pad's places show until each is first used, and after: faint, then nearly nothing.
  static let padPlaceNew = 1.0
  static let padPlaceUsed = 0.35
  /// The soft light under each finger on the pad: a fingertip and a little more across.
  public static let contact: CGFloat = 56
  /// How long a finger's light takes to fade once it lifts.
  public static let contactOut = 0.15
}
