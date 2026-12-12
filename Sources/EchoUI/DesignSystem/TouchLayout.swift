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
  /// The trackpad under the picture: its corner, and how far it stands in from the room's sides.
  static let padCorner: CGFloat = 24
  static let padInset = Spacing.m
  /// How far above the pad's foot its word stands.
  static let padWordBottom = Spacing.m
  /// How thick the pad's lit top edge is.
  static let padHighlight: CGFloat = 1
  /// How far the pad sinks under a tap to click, of its size, and how long the dip and its return take.
  static let padPress: CGFloat = 0.985
  static let padPressIn = 0.06
  static let padPressOut = 0.18
  /// How much more the dip shows as a fade than as a size, where Reduce Motion has it fade: to 85% at its deepest.
  static let padPressFade: CGFloat = 10
  /// How strong the tap a tap to click gives is, of a light impact's: a touch under the hold's, which presses a button
  /// down and keeps it.
  public static let tapFeel: CGFloat = 0.7
  /// The soft light under each finger on the pad: a fingertip and a little more across.
  public static let contact: CGFloat = 56
  /// How long a finger's light takes to fade once it lifts.
  public static let contactOut = 0.15
}
