import CoreGraphics
import Foundation

/// Where a visit's picture stands on its page: under the system's bar with the keys row at its foot, as on an upright
/// phone and an iPad, or at the page's whole height beside a rail that holds the bar's controls and the keys, on the
/// side the person's hand chose (Left Hand in Settings › Touch puts the picture on the left). The rail stands only
/// where it gives a Mac of the usual shape at least ``RailLayout/gain`` times the area the bar and the row leave it, as
/// on a phone held sideways. The rail keeps to the page's safe area at its side; the picture's room keeps to it at
/// its outer side, so the Mac's corners never go under the screen's, except where asked, as while zoomed past Fit,
/// when any corner can be scrolled clear. It asks the room, never the device. Pure.
public struct StageStand: Equatable, Sendable {
  /// Which side of the page the rail stands on.
  public enum Side: Equatable, Sendable {
    /// The page's leading side, the picture on its trailing side.
    case leading
    /// The page's trailing side, the picture on its leading side.
    case trailing
  }

  /// Which side the rail stands on.
  public let side: Side
  /// The rail's frame on the page.
  public let rail: CGRect
  /// The picture's room on the page.
  public let picture: CGRect

  /// Creates the stand.
  ///
  /// - Parameters:
  ///   - side: Which side the rail stands on.
  ///   - rail: The rail's frame on the page.
  ///   - picture: The picture's room on the page.
  package init(side: Side, rail: CGRect, picture: CGRect) {
    self.side = side
    self.rail = rail
    self.picture = picture
  }
}
