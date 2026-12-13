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
  /// How many of the screen's pixels across the pad's grain repeats in: large enough that no repeat shows.
  static let padGrainTile = 128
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
  public static let padStrip: CGFloat = 28
  /// How much larger the corner and the strip are on a pad at least ``padWide`` across, as an iPad's, whose thumb
  /// reaches farther in.
  public static let padPlacesWide: CGFloat = 1.25
  /// How wide a pad is from which its places are larger: past any phone's pad, short of any iPad's.
  public static let padWide: CGFloat = 560
  /// The least height a zoom past Fit shrinks the pad to, as the picture grows over it: a phone's corner and a thumb's
  /// stroke up the strip above it, so every place on the pad still works. Unmeasured.
  public static let padLeast: CGFloat = 120
  /// The least height on a pad at least ``padWide`` across, as an iPad's: its corner and strip are a quarter larger,
  /// and a pad as wide as an iPad's at a phone's least would be a thin band no hand rests a palm beside.
  public static let padLeastWide: CGFloat = 200
  /// The width of the pad's engraved lines: the groove's two sides, the corner's arc, and its picture's line.
  public static let padLine: CGFloat = 1
  /// How far the strip's groove stands in from the pad's top, and from the corner under it.
  static let padGrooveTop: CGFloat = 14
  static let padGrooveFoot: CGFloat = 8
  /// How much of the groove at each end fades out, of its length, so it reads as cut into the pad, not drawn on it.
  static let padGrooveFade: CGFloat = 0.12
  /// The chevrons at the groove's ends, which say the strip scrolls until it is first used: their size.
  static let padStripChevron: CGFloat = 8
  /// The secondary click's picture in the corner until it is first used, and how far it stands in from the corner's
  /// outer sides.
  static let padCornerMark = CGSize(width: 12, height: 18)
  static let padCornerMarkInset = CGSize(width: 14, height: 12)
  /// How much the pad's places show until each is first used, and after: faint, then nearly nothing.
  static let padPlaceNew = 1.0
  static let padPlaceUsed = 0.45
  /// The soft press under each finger on the pad: a fingertip across.
  public static let contact: CGFloat = 44
  /// How far into the press its light reaches at full and at its softer step, of its half width, past which it fades
  /// to nothing at its edge.
  public static let contactSteps: [CGFloat] = [0, 0.55, 0.72]
  /// How long a finger's press takes to fade once it lifts, and its trail once it rests.
  public static let contactOut = 0.15
  /// The short trail a moving finger leaves on the pad: how wide.
  public static let trail: CGFloat = 14
  /// How far back along a moving finger's path its trail reaches.
  public static let trailLength: CGFloat = 140
  /// How long the trail waits after the finger's last move before it fades.
  public static let trailRest = 0.06
  /// The thumb that rides under a finger scrolling from the strip: its size.
  public static let stripThumb = CGSize(width: 6, height: 44)
  /// How long the thumb stays after the strip's last scroll before it fades, and how long a corner's tap shows.
  public static let placeLinger = 0.3
  /// How far the ring a tap in the corner opens, from under the finger.
  public static let cornerRing: CGFloat = 44
}
