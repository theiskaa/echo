import SwiftUI

/// Whether a visit hides the status bar. The bar over a visit stands where the system's own bars stand on every page,
/// never moved up into the status bar's place by the screen's top corners. So a visit in a window that fills its
/// screen hides the status bar only where the bar keeps its place without it: under a phone's camera, whose room the
/// window's top keeps either way, and on an open iPhone Duo, where the status bar shares the bar's row. Where the
/// status bar alone makes the window's top, as on an iPad, it stays. A window beside others keeps it too, as its top
/// holds the window's own buttons. It asks the window's safe area, never the device, and only while the status bar
/// shows: an open iPhone Duo's top reads 82 points with it and 0 without, its bar at 24 to 82 either way (iPhone Duo
/// simulator, iOS 27.2), so asked again there the rule would show it, then hide it, without end. One it hid stays
/// hidden for as long as the visit fills the screen. Pure.
enum StatusBarRule {
  /// The most a status bar alone takes at a window's top: a deeper top inset holds a camera, or the row an open
  /// iPhone Duo's status bar shares with the bar, and the bar keeps its place while the status bar hides.
  static let alone: CGFloat = 32

  /// Whether the status bar hides.
  ///
  /// - Parameters:
  ///   - visit: Whether a visit's page is in sight, from connecting on: hidden only as the picture comes, a Duo's clock
  ///     would give its place to the bar just after the bar's controls took theirs, which then moved twice.
  ///   - fillsScreen: Whether the window fills its screen.
  ///   - top: The window's top inset.
  ///   - hidden: Whether the status bar is hidden already, by this rule's last answer.
  /// - Returns: Whether it does.
  static func hides(visit: Bool, fillsScreen: Bool, top: CGFloat, hidden: Bool) -> Bool {
    visit && fillsScreen && (hidden || top > alone)
  }
}
