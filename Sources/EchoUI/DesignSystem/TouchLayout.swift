import SwiftUI

/// The sizes of what fingers on the Mac's picture show. Only iOS draws them, so each is iOS's alone, and none depends
/// on the window's size: they are marks under a finger, the same on a phone.
public enum TouchLayout {
  /// The pointer Trackpad mode draws: its symbol's size, the Mac's pointer at a size a person reads at arm's length.
  public static let cursor: CGFloat = 22
  /// The badge a copy's or a link's pointer wears at its foot: half the pointer's size, as on the Mac's own.
  public static let cursorBadge: CGFloat = 11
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
  /// How strong the tap a tap to click gives is, of a light impact's: a touch under the hold's, which presses a button
  /// down and keeps it.
  public static let tapFeel: CGFloat = 0.7
  /// The pad's corner whose tap right-clicks, as a MacBook's: a thumb's tap and a little more, so it steals no click
  /// meant for the pad. Unmeasured: checked on a device before it is called right.
  public static let padCornerPlace = CGSize(width: 64, height: 56)
  /// How much larger the corner is on a pad at least ``padWide`` across, as an iPad's, whose thumb reaches farther in.
  public static let padPlacesWide: CGFloat = 1.25
  /// How wide a pad is from which its corner is larger: past any phone's pad, short of any iPad's.
  public static let padWide: CGFloat = 560
  /// The least height a zoom past Fit shrinks the pad to, as the picture grows over it: a phone's corner and two
  /// fingers' scroll above it, so every gesture on the pad still works. Unmeasured.
  public static let padLeast: CGFloat = 120
  /// The least height on a pad at least ``padWide`` across, as an iPad's: its corner is a quarter larger,
  /// and a pad as wide as an iPad's at a phone's least would be a thin band no hand rests a palm beside.
  public static let padLeastWide: CGFloat = 200
  /// The least height a keyboard, or the strip of typed text, leaves a pad at least ``padWide`` across: over the 44
  /// points an unfolded iPhone Duo's keyboard leaves, a band too thin to use, and under the 105 it leaves half open.
  static let padShortestWide: CGFloat = 100
  /// The least height a keyboard, or the strip of typed text, leaves a pad before it goes and the picture is the pad:
  /// ``padShortestWide``, and on a phone's a fingertip, as with more it would come and go with the strip while the
  /// person types.
  ///
  /// - Parameter width: The pad's width.
  /// - Returns: The height.
  public static func padShortest(across width: CGFloat) -> CGFloat {
    width >= padWide ? padShortestWide : contact
  }
  /// The width of the pad's engraved lines: the corner's arc, and its picture's line.
  public static let padLine: CGFloat = 1
  /// The secondary click's picture in the corner until it is first used, and how far it stands in from the corner's
  /// outer sides.
  static let padCornerMark = CGSize(width: 12, height: 18)
  static let padCornerMarkInset = CGSize(width: 14, height: 12)
  /// How much the pad's corner shows until it is first used, and after: faint, then nearly nothing.
  static let padPlaceNew = 1.0
  static let padPlaceUsed = 0.45
  /// The flat press under each finger on the pad: a fingertip across.
  public static let contact: CGFloat = 44
  /// The width of the crisp ring round a finger's press.
  public static let contactRing: CGFloat = 1.5
  /// How long a finger's press takes to fade once it lifts, and its trail once it rests.
  public static let contactOut = 0.15
  /// The short trail a moving finger leaves on the pad: how wide.
  public static let trail: CGFloat = 14
  /// How far back along a moving finger's path its trail reaches.
  public static let trailLength: CGFloat = 140
  /// How long the trail waits after the finger's last move before it fades.
  public static let trailRest = 0.06
  /// How long a corner's tap shows.
  public static let placeLinger = 0.3
  /// How far the ring a tap in the corner opens, from under the finger.
  public static let cornerRing: CGFloat = 44
  /// How wide the ring is that marks a drag's button still down where its finger lifted: a fingertip's.
  public static let heldRing: CGFloat = 44
  /// How far in from the pad's top the words stand that say the lock holds a drag.
  static let padNoteInset: CGFloat = 12
}
