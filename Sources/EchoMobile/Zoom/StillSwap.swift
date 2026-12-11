import CoreGraphics

/// When a new generation's pictures take the place of the still of the picture before: at once where the still is
/// magnified past its own pixels, as after a zoom in from Fit, since a coarse key frame at the screen's pixels is
/// already sharper; and only once the pictures that sharpen it have come where the still is about as sharp as the
/// screen, as after a pan at the same zoom, so the view never goes soft after being sharp. Pure.
nonisolated enum StillSwap {
  /// How many pictures of a generation sharpen its key frame enough.
  static let sharpening = 3
  // The still's pixels for each of the screen's, past which it is about as sharp as the screen.
  private static let sharp: CGFloat = 0.9

  /// How many pictures of the new generation are drawn before they take the still's place.
  ///
  /// - Parameters:
  ///   - pixels: The still's pixels across.
  ///   - screen: The screen's pixels it spans across, where it shows.
  /// - Returns: How many.
  static func pictures(still pixels: CGFloat, spans screen: CGFloat) -> Int {
    screen > 0 && pixels / screen >= sharp ? sharpening : 1
  }
}
