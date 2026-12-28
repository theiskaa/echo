import SwiftUI

/// What the pad says while a Mac is looked for: its sizes, and when the pad holds it. Pure.
enum PadSearchLayout {
  /// How wide its words run before they wrap, so what to check takes two even lines.
  static let width: CGFloat = 250

  /// How wide they run at a text size: the pad's whole width at the accessibility sizes, where two lines never hold
  /// them.
  ///
  /// - Returns: The most width.
  static func width(at typeSize: DynamicTypeSize) -> CGFloat {
    typeSize.isAccessibilitySize ? .infinity : width
  }

  /// The least height of a pad it stands on: the turning ring, the title and three lines at the keys' largest text.
  static let leastPad: CGFloat = 190
  /// How much of the page's ground lies over a paused picture whose pad says why, so it fades into the page.
  static let fade = 0.55
}
