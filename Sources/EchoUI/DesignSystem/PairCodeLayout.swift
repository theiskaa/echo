import SwiftUI

/// The sizes of the code a Mac shows for an iPhone or iPad to scan, and of the sheet it shows on.
public enum PairCodeLayout {
  /// The least the code's modules take across, so a phone reads it off the screen at arm's length. Not measured
  /// yet: the code of the longest invite has 69 modules a side, which this draws at 4 points each.
  static let side: CGFloat = 220
  static let tileRadius: CGFloat = 14
  /// The sheet's width.
  public static let width: CGFloat = 340
  /// The tile's side, the same with any code and with none, so the sheet holds its height: room for the code of every
  /// size a QR code up to version 13 has, the most an invite takes, each with at least its quiet zone around it: the
  /// four modules of white a scanner needs on every side, as the QR standard asks. The layout's test checks each size.
  static let tile: CGFloat = 320
  /// The side the tile shows at on the sheet: the whole tile, its code and its quiet zone drawn smaller together.
  static let shown: CGFloat = 220
  /// How much smaller the tile draws on the sheet than it is laid out.
  static let shownScale = shown / tile
  static let shownRadius = tileRadius * shownScale
  /// The iPhone and iPad above the code, and the iPhone above the question.
  static let deviceGlyph: CGFloat = 34
  static let askingGlyph: CGFloat = 64
  /// The width the ways to pair without a camera wrap to.
  static let helpWidth: CGFloat = 240

  /// How large each module draws: a whole number of points, so every edge falls on a pixel, and large enough for the
  /// code to be ``side`` across.
  ///
  /// - Parameter modules: How many modules the code has a side.
  /// - Returns: A module's side, in points.
  public static func module(of modules: Int) -> CGFloat {
    let exact = side / CGFloat(max(modules, 1))
    return exact.rounded(.up)
  }

  /// How far inside the tile the code's modules start, on every side: a whole number of points, so the modules stay
  /// on pixels, and never less than the quiet zone.
  ///
  /// - Parameter modules: How many modules the code has a side.
  /// - Returns: The margin, in points.
  public static func margin(of modules: Int) -> CGFloat {
    let around = (tile - module(of: modules) * CGFloat(modules)) / 2
    return around.rounded(.down)
  }
}
