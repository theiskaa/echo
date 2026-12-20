import SwiftUI

/// The permission guide's sizes: the card beside System Settings, its icon to drag, its steps and the ghost that shows
/// the way.
public enum GuideLayout {
  /// The card's width: room for a step's line beside its mark, narrow enough to sit beside System Settings.
  public static let width: CGFloat = 300
  /// The well the icon sits in: the icon and its margin.
  static let well: CGFloat = 96
  /// Echo's icon to drag, and the ghost's, the size Finder shows an app at.
  public static let icon: CGFloat = 64
  /// A step's number, tick or dot.
  static let stepMark: CGFloat = 20
  /// How far a step's mark sits with its middle above the line's baseline: half the body's cap height, so the mark
  /// centres on the step's first line.
  static let stepMarkLift: CGFloat = 4.5
  /// How much of the ghost shows at most, so it reads as a demonstration and never as a second icon.
  static let ghostOpacity = 0.7
  /// How far the ghost's overlay reaches past System Settings and the card, so the ghost is never cut at their edges.
  public static let ghostMargin: CGFloat = 80
  /// The hand carrying the ghost.
  static let ghostHand: CGFloat = 22
  /// How far the hand sits past the icon's corner.
  static let ghostHandOffset: CGFloat = 8
  /// The card's gap from System Settings' window, as between two windows placed side by side.
  public static let besideGap: CGFloat = 16
  /// The card's gap from the screen's left edge when it can't sit beside System Settings.
  public static let asideGap: CGFloat = 40
  /// How far, in points, a place may be for the card to take it at once: a window dragged moves a few points a frame,
  /// so the card keeps up; farther, as after System Settings zooms, it glides.
  public static let jump: CGFloat = 24
  /// How far, in points, System Settings must move before the card follows, so rounding never makes it shiver.
  public static let slack: CGFloat = 1
  /// The card's opacity while the person drags Echo, so it steps back from the list.
  public static let dragging: CGFloat = 0.5
}
