import CoreGraphics
import EchoUI
import Foundation

/// When the zoom hint shows, and what it says: it shows as the person moves the view by hand, a pinch, a pan, a double
/// tap, a key, a menu, the bar, the pointer's push or glide, or a kept zoom opening, holds while they go on, and goes
/// ``Motion/zoomHintHold`` after the last; the caret's moves and the typing zoom never show it, as the person is
/// watching the caret and the keyboard says why. It says the zoom in whole percents, "Fit" at Fit, and past Fit a
/// tiny outline of the Mac's display with the part that shows, which at the accessibility text sizes goes, leaving
/// the figure. Pure.
nonisolated struct ZoomHint: Equatable {
  /// What moved the view.
  enum Mover: Equatable {
    /// The person's hand.
    case hand
    /// The caret, or the typing zoom.
    case typing
  }

  /// When the view last moved by hand while it shows; nil while it doesn't.
  private(set) var moved: Duration?

  /// The view moved: by hand, the hint shows, or holds on; by typing, it stays as it is.
  ///
  /// - Parameters:
  ///   - mover: What moved it.
  ///   - now: When.
  /// - Returns: Whether it shows now.
  mutating func moved(by mover: Mover, at now: Duration) -> Bool {
    if mover == .hand {
      moved = now
    }
    return shows(at: now)
  }

  /// Whether it shows at `now`: within ``Motion/zoomHintHold`` of the last move by hand.
  ///
  /// - Parameter now: When.
  /// - Returns: Whether it shows.
  func shows(at now: Duration) -> Bool {
    moved.map { now - $0 < Motion.zoomHintHold } ?? false
  }

  /// How long until it goes, from `now`; nil while it doesn't show.
  ///
  /// - Parameter now: When.
  /// - Returns: How long.
  func goes(after now: Duration) -> Duration? {
    guard let moved, shows(at: now) else {
      return nil
    }
    return Motion.zoomHintHold - (now - moved)
  }

  /// It went.
  mutating func went() {
    moved = nil
  }

  /// The zoom in figures: Fit's name at Fit, else whole percents, "62%".
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  ///   - fitName: Fit's name.
  /// - Returns: The figure.
  static func figure(_ value: CGFloat, fit: CGFloat, fitName: String) -> String {
    guard pastFit(value, fit: fit) else {
      return fitName
    }
    return Double(value)
      .formatted(.percent.precision(.fractionLength(0)))
  }

  /// Whether a zoom shown is past Fit, beyond what rounding at Fit leaves.
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  /// - Returns: Whether it is.
  static func pastFit(_ value: CGFloat, fit: CGFloat) -> Bool {
    value > fit * (1 + atFit)
  }

  /// The outline of the Mac's display: ``ZoomHintLook/outline`` wide, in its shape.
  ///
  /// - Parameter display: The display's size.
  /// - Returns: The outline's size; none for a display of no size.
  static func outline(_ display: CGSize) -> CGSize {
    guard display.width > 0, display.height > 0 else {
      return .zero
    }
    return CGSize(width: ZoomHintLook.outline, height: ZoomHintLook.outline * display.height / display.width)
  }

  /// The part that shows, filled in the outline.
  ///
  /// - Parameters:
  ///   - shown: What of the display shows, as shares of it.
  ///   - outline: The outline's size.
  /// - Returns: Its frame in the outline.
  static func part(_ shown: CGRect, in outline: CGSize) -> CGRect {
    let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
    let part = shown.intersection(whole)
    guard !part.isNull else {
      return .zero
    }
    return CGRect(
      x: part.minX * outline.width,
      y: part.minY * outline.height,
      width: part.width * outline.width,
      height: part.height * outline.height
    )
  }

  /// Whether the outline shows: past Fit, and not at the accessibility text sizes, where the figure alone stays.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the zoom is past Fit.
  ///   - largeText: Whether the person's text is at an accessibility size.
  /// - Returns: Whether it shows.
  static func showsOutline(zoomed: Bool, largeText: Bool) -> Bool {
    zoomed && !largeText
  }

  // How near Fit, as a share of it, a zoom still reads as Fit, so rounding at Fit never says a percent.
  private static let atFit: CGFloat = 0.005
}
