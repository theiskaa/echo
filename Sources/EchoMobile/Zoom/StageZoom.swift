import CoreGraphics
import EchoUI

/// How large the picture shows on the stage: at Fit, or zoomed to any size from Fit to the most, in screen points for
/// each of the Mac's points, so 1 is 100%. Fit follows the picture's room, so a turn fits it afresh, and a zoom at or
/// under the room's Fit is Fit. Pure.
nonisolated enum StageZoom: Equatable {
  /// As large as fits the room.
  case fit
  /// This many screen points for each of the Mac's points.
  case zoomed(CGFloat)

  /// The most the picture zooms to: three screen points for each of the Mac's points, where past 100% the Mac's pixels
  /// are only enlarged. A starting value.
  static let most: CGFloat = 3
  /// How near Fit, as a share of it, a zoom that ends lands on Fit. A starting value.
  static let fitReach: CGFloat = 0.08

  /// The zoom at a size, in a room whose Fit is `fit`: Fit at or under it, and never past the most.
  ///
  /// - Parameters:
  ///   - value: The size, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit, as a size.
  init(_ value: CGFloat, fit: CGFloat) {
    self = value <= fit ? .fit : .zoomed(min(value, Self.top(fit: fit)))
  }

  /// Where a zoom that ends at a size settles: on Fit within ``fitReach`` of it, else where it ended, kept between Fit
  /// and the most.
  ///
  /// - Parameters:
  ///   - value: Where it ended, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit, as a size.
  /// - Returns: The zoom.
  static func settled(_ value: CGFloat, fit: CGFloat) -> StageZoom {
    StageZoom(value <= fit * (1 + fitReach) ? fit : value, fit: fit)
  }

  /// Its size in a room whose Fit is `fit`, between Fit and the most.
  ///
  /// - Parameter fit: The room's Fit, as a size.
  /// - Returns: The size, in screen points for each of the Mac's points.
  func value(fit: CGFloat) -> CGFloat {
    switch self {
    case .fit: fit
    case .zoomed(let value): min(max(value, fit), Self.top(fit: fit))
    }
  }

  /// Fit, or 100% for any zoom past Fit, where the picture has its whole room and scrolls in it.
  var scale: ViewerScale {
    self == .fit ? .fit : .actual
  }

  // The most in a room whose Fit is already more, as for a small Mac on a large screen: Fit.
  private static func top(fit: CGFloat) -> CGFloat {
    max(fit, most)
  }
}
