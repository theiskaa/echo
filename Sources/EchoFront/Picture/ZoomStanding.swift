import CoreGraphics
import EchoModel

/// Where a zoom stands as the window's controls and the View menu say it: Fit, 100%, or between, where neither of the
/// two shows chosen, and whether Zoom In and Zoom Out go anywhere from it: out from any zoom past Fit, in up to the
/// most. Pure.
package struct ZoomStanding: Equatable, Sendable {
  /// Fit, or 100% for any zoom past Fit.
  package var scale: ViewerScale
  /// Whether the zoom is past Fit but not at 100%, so neither of the two shows chosen.
  package var between: Bool
  /// Whether Zoom In zooms: below the most.
  package var zoomsIn: Bool
  /// Whether Zoom Out zooms: past Fit.
  package var zoomsOut: Bool

  /// At Fit, in a room whose Fit is below the most.
  package static let fit = ZoomStanding(scale: .fit, between: false, zoomsIn: true, zoomsOut: false)

  /// Creates the standing from its parts.
  ///
  /// - Parameters:
  ///   - scale: Fit, or 100% for any zoom past Fit.
  ///   - between: Whether the zoom is past Fit but not at 100%.
  ///   - zoomsIn: Whether Zoom In zooms.
  ///   - zoomsOut: Whether Zoom Out zooms.
  package init(scale: ViewerScale, between: Bool, zoomsIn: Bool, zoomsOut: Bool) {
    self.scale = scale
    self.between = between
    self.zoomsIn = zoomsIn
    self.zoomsOut = zoomsOut
  }

  /// Where `zoom` stands in a room whose Fit is `fit`.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - fit: The room's Fit, as a size.
  package init(_ zoom: PictureZoom, fit: CGFloat) {
    let value = zoom.value(fit: fit)
    let pastFit = zoom != .fit
    self.init(
      scale: zoom.scale,
      between: pastFit && !ZoomHint.isActual(value),
      zoomsIn: value * (1 + Self.atMost) < PictureZoom.top(fit: fit),
      zoomsOut: pastFit
    )
  }

  // How near the most, as a share of it, a zoom counts as at the most, as a settle on it may rest a hair off it.
  private static let atMost: CGFloat = 0.005
}
