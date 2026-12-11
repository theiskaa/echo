import SwiftUI

/// The sizes of the code a Mac shows for an iPhone or iPad to scan, and of the sheet it shows on.
public enum PairCodeLayout {
  /// The least the code's modules take across, so a phone reads it off the screen at arm's length. Not measured
  /// yet: the code of the longest invite has 57 modules a side, which this draws at 4 points each.
  static let side: CGFloat = 220
  /// The white margin a scanner needs on every side of a code, in modules, as the QR standard asks.
  static let quietZone = 4
  static let tileRadius: CGFloat = 14
  /// The sheet's width.
  public static let width: CGFloat = 380
  /// The room the code's tile keeps while it has no code to show, so the sheet holds its height.
  static let emptyTile: CGFloat = 260
  static let buttonGap: CGFloat = 18

  /// How large each module draws: a whole number of points, so every edge falls on a pixel, and large enough for the
  /// code to be ``side`` across.
  ///
  /// - Parameter modules: How many modules the code has a side.
  /// - Returns: A module's side, in points.
  public static func module(of modules: Int) -> CGFloat {
    let exact = side / CGFloat(max(modules, 1))
    return exact.rounded(.up)
  }

  /// How large the code's tile draws, with its quiet zone.
  ///
  /// - Parameter modules: How many modules the code has a side.
  /// - Returns: The tile's side, in points.
  public static func tile(of modules: Int) -> CGFloat {
    module(of: modules) * CGFloat(modules + 2 * quietZone)
  }
}
