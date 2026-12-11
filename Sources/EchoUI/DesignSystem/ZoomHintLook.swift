import SwiftUI

/// The zoom hint on iOS, the small capsule under the bar while the person moves the view of the Mac's picture, as the
/// stage draws it without SwiftUI: the overlay chip's look, smaller, with the zoom in figures and a tiny outline of the
/// Mac's display with the part that shows filled in.
public enum ZoomHintLook {
  /// Its ground, as the overlay chips'.
  public static let ground = Palette.overlay
  /// Its figure and the outline's line.
  public static let ink = Palette.overlayText
  /// How much of the ink the outline's line takes.
  public static let line = 0.7
  /// How much of the ink the outline's line takes with Increase Contrast.
  public static let lineStrong = 1.0
  /// How much of the ink the part that shows takes.
  public static let part = 0.45
  /// How much of the ink the part that shows takes with Increase Contrast.
  public static let partStrong = 0.8
  /// How wide the outline's line is.
  public static let lineWidth: CGFloat = 1
  /// How wide the outline is; its height follows the display's shape.
  public static let outline: CGFloat = 40
  /// The outline's corner.
  public static let outlineCorner: CGFloat = 2
  /// The capsule's height at the default text size; it grows with the figure.
  public static let height: CGFloat = 28
  /// The room inside the capsule's ends.
  public static let padding = Spacing.m
  /// The room between the figure and the outline.
  public static let gap = Spacing.s
  /// How far under the top of what shows the capsule stands.
  public static let top = Spacing.s
  /// The figure's size at the default text size, as the footnote style's.
  public static let figureSize: CGFloat = 13
}
