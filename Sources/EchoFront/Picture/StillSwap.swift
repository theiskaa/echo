import CoreGraphics
import EchoViewer

/// When a new generation's pictures take the place of the still of the picture before: at its first picture where the
/// still is magnified past its own pixels, as after a zoom in from Fit, since a coarse key frame at the screen's pixels
/// is already sharper; and where the still is about as sharp as the screen, as after a pan at the same zoom, only at a
/// picture as fine, or one that changes what shows, so the view never goes soft after being sharp and never hides
/// typing behind an old still. The wait for a fine one ends ``Motion/sharpenWait`` after the first picture. Pure.
package enum StillSwap {
  /// The coarsest encoding a picture may have and still take the place of a sharp still: within one step of the
  /// Mac's sharpening of a still screen.
  package static let detailed: UInt8 = 26
  // The still's pixels for each of the screen's, past which it is about as sharp as the screen.
  private static let sharp: CGFloat = 0.9

  /// Whether a still is about as sharp as the screen where it shows.
  ///
  /// - Parameters:
  ///   - pixels: The still's pixels across.
  ///   - screen: The screen's pixels it spans across, where it shows.
  /// - Returns: Whether it is.
  package static func isSharp(still pixels: CGFloat, spans screen: CGFloat) -> Bool {
    screen > 0 && pixels / screen >= sharp
  }

  /// Whether a picture of the new generation takes the still's place.
  ///
  /// - Parameters:
  ///   - picture: The frame drawn.
  ///   - overSharp: Whether the still is about as sharp as the screen.
  /// - Returns: Whether it does.
  package static func reveals(_ picture: PictureTag, overSharp: Bool) -> Bool {
    !overSharp || picture.qp <= detailed || picture.isChange
  }
}
