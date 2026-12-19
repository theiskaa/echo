import SwiftUI

/// The room kept around the place the person types at, so nothing over the picture hides it: what shows moves the
/// caret this far clear of a keyboard floating over it, and the picture's card, risen clear of a keyboard, shows the
/// place this far from what covers it or from the bar.
public enum CaretRoom {
  /// How far clear of a floating keyboard the caret comes to show.
  public static let clearance = Spacing.l
  /// How far above what covers the picture's room, or below the bar, the place the person works at shows once the
  /// card moves it clear.
  public static let margin = Spacing.l
  /// Where the caret may go in what shows while the person types before the view follows it, and where it comes back
  /// to. Typing on along a line, it starts at four fifths across and comes back to three fifths: a fifth of what shows
  /// of new words between moves, as on a phone at 100% with the Mac's 13-point text some fifteen characters, against
  /// one move a character when the view came back only to the edge it crossed. A line's start comes to a quarter
  /// across, a new place a third across and halfway down, and down the view moves past a quarter from the top or a
  /// fifth from the foot. A caret's edge moving under a point and a half is the same caret told again.
  public static let zone = CaretZone(
    start: 0.8,
    land: 0.6,
    lineStart: 0.25,
    top: 0.25,
    bottom: 0.8,
    across: 1.0 / 3,
    down: 0.5,
    still: 1.5,
    lines: 3
  )
}
