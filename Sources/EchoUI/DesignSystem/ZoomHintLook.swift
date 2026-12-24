import SwiftUI

/// The zoom hint on iOS, the small capsule under the bar while the person moves the view of the Mac's picture, and the
/// map of the Mac's display in the corner while zoomed, as the stage draws them without SwiftUI: the overlay chip's
/// look, smaller, the hint with the zoom in words and the map with the part that shows outlined.
public enum ZoomHintLook {
  /// Its ground, as the overlay chips'.
  public static let ground = Colors.overlay
  /// Its words, and the map's lines.
  public static let ink = Colors.overlayText
  /// How much of the ink the map's outline takes.
  public static let line = 0.7
  /// How much of the ink the map's outline takes with Increase Contrast.
  public static let lineStrong = 1.0
  /// How much of the ink fills the part that shows, outlined in the ink.
  public static let part = 0.3
  /// How much of the ink fills the part that shows with Increase Contrast.
  public static let partStrong = 0.6
  /// How wide the map's lines are.
  public static let lineWidth: CGFloat = 1
  /// How wide the accent line is along the map's edge the pointer pushes the view toward.
  public static let pushWidth: CGFloat = 3
  /// The room the map fits the display's shape into, in the corner of what shows of the picture.
  public static let map = CGSize(width: 84, height: 54)
  /// The map's corner.
  public static let mapCorner: CGFloat = 9
  /// The corner of the part that shows in the map.
  public static let partCorner: CGFloat = 2
  /// How far in from the corner of what shows of the picture the map stands.
  public static let mapInset = Spacing.s
  /// How far down from the top of what shows the map and the hint's reach go at most: the map's foot at its tallest.
  public static let foot = mapInset + map.height
  /// The capsule's height at the default text size; it grows with the figure.
  public static let height: CGFloat = 28
  /// The room inside the capsule's ends.
  public static let padding = Spacing.m
  /// The room over and under the words, at the larger text sizes.
  public static let gap = Spacing.s
  /// How far under the top of what shows the capsule stands.
  public static let top = Spacing.s
  /// The least a finger's target of the hint or the map spans each way, however small either draws: the least target
  /// Apple's guidelines give a touch.
  public static let reach: CGFloat = 44
  /// The ground of the round buttons while they stand on the pad, whose face is calm: a quiet grey.
  public static let padGround = Colors.fill
  /// Their symbols on the pad.
  public static let padInk = Colors.padInkSoft
  /// The side of the round buttons that show while Echo's keyboard is up, on the pad or in the map's place: Show Map,
  /// and Back to Last Click.
  public static let button: CGFloat = 32
  /// The size of their symbols.
  public static let buttonSymbol: CGFloat = 14
  /// Show Map's symbol.
  public static let showMapSymbol = "map"
  /// Back to Last Click's symbol.
  public static let backToClickSymbol = "cursorarrow.click"
  /// The figure's size at the default text size, as the footnote style's.
  public static let figureSize: CGFloat = 13
}
