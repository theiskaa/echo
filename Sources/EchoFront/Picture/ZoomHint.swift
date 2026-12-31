import CoreGraphics
import Foundation

/// When the zoom hint shows, and what it says: it shows as the person moves the view by hand, a pinch, a pan, a double
/// tap, a key, a menu, the bar, a window chosen, the pointer's push or glide, or a kept zoom opening, holds while they
/// go on, and goes ``hold`` after the last; the caret's moves and the typing zoom never show it, as the person is
/// watching the caret and the keyboard says why. It says the zoom as a person sees it: "Fit" at Fit, "Actual size" at
/// 100%, and otherwise how many times Fit it is, "2×" or "3.5×"; the map in the corner says where (``ZoomMap``). Pure.
package struct ZoomHint: Equatable {
  /// What moved the view.
  package enum Mover: Equatable {
    /// The person's hand.
    case hand
    /// The caret, or the typing zoom.
    case typing
    /// A window the person chose, which the picture zooms to.
    case window
  }

  /// How long the hint holds after the view last moved by hand, before it fades.
  package static let hold = Duration.seconds(1)

  /// When the view last moved by hand while it shows; nil while it doesn't.
  package private(set) var moved: Duration?

  // How long it holds after the view last moved by hand.
  private let holds: Duration

  /// Creates the rule while what it shows doesn't show.
  ///
  /// - Parameter hold: How long it holds after the view last moved by hand, the hint's own unless said.
  package init(hold: Duration = ZoomHint.hold) {
    holds = hold
  }

  /// The view moved: by hand or to a window, the hint shows, or holds on; by typing, it stays as it is.
  ///
  /// - Parameters:
  ///   - mover: What moved it.
  ///   - now: When.
  /// - Returns: Whether it shows now.
  package mutating func moved(by mover: Mover, at now: Duration) -> Bool {
    if mover != .typing {
      moved = now
    }
    return shows(at: now)
  }

  /// Whether it shows at `now`: within its hold of the last move by hand.
  ///
  /// - Parameter now: When.
  /// - Returns: Whether it shows.
  package func shows(at now: Duration) -> Bool {
    moved.map { now - $0 < holds } ?? false
  }

  /// How long until it goes, from `now`; nil while it doesn't show.
  ///
  /// - Parameter now: When.
  /// - Returns: How long.
  package func goes(after now: Duration) -> Duration? {
    guard let moved, shows(at: now) else {
      return nil
    }
    return holds - (now - moved)
  }

  /// It went.
  package mutating func went() {
    moved = nil
  }

  /// The zoom in words: Fit's name at Fit, Actual Size's at 100%, one of the Mac's points to a point of the screen,
  /// and otherwise how many times Fit it is, to a tenth where it isn't whole: "2×", "3.5×".
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  ///   - fitName: Fit's name.
  ///   - actualName: Actual Size's name.
  ///   - locale: How the figure is written, as the person's region writes a tenth.
  /// - Returns: The words.
  package static func figure(
    _ value: CGFloat,
    fit: CGFloat,
    fitName: String,
    actualName: String,
    locale: Locale = .autoupdatingCurrent
  ) -> String {
    guard pastFit(value, fit: fit) else {
      return fitName
    }
    guard !isActual(value) else {
      return actualName
    }
    let style = FloatingPointFormatStyle<Double>.number
      .precision(.fractionLength(0...1))
      .locale(locale)
    let times = Double(value / fit)
      .formatted(style)
    return "\(times)×"
  }

  /// Whether a zoom shown is past Fit, beyond what rounding at Fit leaves.
  ///
  /// - Parameters:
  ///   - value: The zoom shown, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit.
  /// - Returns: Whether it is.
  package static func pastFit(_ value: CGFloat, fit: CGFloat) -> Bool {
    value > fit * (1 + atFit)
  }

  /// Whether a zoom shown is 100%, within what a settle on it may leave.
  ///
  /// - Parameter value: The zoom shown, in screen points for each of the Mac's points.
  /// - Returns: Whether it is.
  package static func isActual(_ value: CGFloat) -> Bool {
    abs(value - 1) <= atActual
  }

  // How near Fit, as a share of it, a zoom still is Fit, so rounding there never says a multiple, and a picture caught
  // by a finger as it settles still only fills its room: about 2 points of a phone's width. Not measured.
  private static let atFit: CGFloat = 0.005
  // How near 100% a zoom still reads as Actual Size, as a settle on 100% may rest a hair off it.
  private static let atActual: CGFloat = 0.005
}
