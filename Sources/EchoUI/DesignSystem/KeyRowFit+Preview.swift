import SwiftUI

extension KeyRowFit {
  /// How the keys row is drawn in Customize Keys: laid out at the window's width, and made smaller, never larger,
  /// where the page it is drawn on is narrower than the window.
  ///
  /// - Parameters:
  ///   - width: The window's width the row lays out at; nil for the page's own.
  ///   - room: The page's width.
  /// - Returns: The width the row lays out at, and how much of its size it is drawn at.
  static func preview(width: CGFloat?, room: CGFloat) -> (width: CGFloat, scale: CGFloat) {
    let width = width ?? room
    return (width, width > .zero ? min(room / width, 1) : 1)
  }
}
