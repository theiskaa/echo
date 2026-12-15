import CoreGraphics

/// The room kept around the place the person types at, so nothing over the picture hides it: what shows moves the
/// caret this far clear of a keyboard floating over it, and the picture's card, risen clear of a keyboard, shows the
/// place this far from what covers it or from the bar.
public enum CaretRoom {
  /// How far clear of a floating keyboard the caret comes to show.
  public static let clearance = Spacing.l
  /// How far above what covers the picture's room, or below the bar, the place the person works at shows once the
  /// card moves it clear.
  public static let margin = Spacing.l
}
