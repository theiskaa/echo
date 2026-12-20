import CoreGraphics
import Foundation

/// A zoom past Fit while the picture's room is a trackpad that has a pad at Fit: the display's shape and how many times
/// Fit the zoom is, by which the pad under the picture shrinks and the picture's room grows (``PadRoom``).
public struct ZoomedPad: Equatable, Sendable {
  /// The shown display's shape.
  public var display: CGSize
  /// How many times Fit the zoom is.
  public var zoom: CGFloat

  /// Creates the zoom.
  ///
  /// - Parameters:
  ///   - display: The shown display's shape.
  ///   - zoom: How many times Fit the zoom is.
  public init(display: CGSize, zoom: CGFloat) {
    self.display = display
    self.zoom = zoom
  }
}
