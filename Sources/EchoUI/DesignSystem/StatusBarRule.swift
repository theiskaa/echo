import SwiftUI

/// Whether a visit hides the status bar. The bar over a visit stands under the status bar's room, as the system's own
/// bars stand on every page, never in its place by the screen's top corners. So a visit in a window that fills its
/// screen hides the status bar only where the window's top keeps that room whether or not it shows, as under a phone's
/// camera, which hiding it gives nothing of to the bar; where the status bar alone makes the window's top, as on an
/// iPad, it stays. A window beside others keeps it too, as its top holds the window's own buttons. It asks the
/// window's safe area, never the device. Pure.
enum StatusBarRule {
  /// The most a status bar alone takes at a window's top: a deeper top inset holds a camera, and keeps its room while
  /// the status bar hides.
  static let alone: CGFloat = 32

  /// Whether the status bar hides.
  ///
  /// - Parameters:
  ///   - visit: Whether a visit's picture is in sight.
  ///   - fillsScreen: Whether the window fills its screen.
  ///   - top: The window's top inset.
  /// - Returns: Whether it does.
  static func hides(visit: Bool, fillsScreen: Bool, top: CGFloat) -> Bool {
    visit && fillsScreen && top > alone
  }
}
