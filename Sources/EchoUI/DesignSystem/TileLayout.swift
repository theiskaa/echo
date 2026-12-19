import SwiftUI

/// A settings icon's proportions, as shares of its side, so one icon draws the same at every size.
enum TileLayout {
  /// The box the symbol is fitted in, so wide symbols shrink rather than touch the edges, and the symbol's weight.
  static let glyphBox = CGSize(width: 0.72, height: 0.64)
  static let glyphWeight = Font.Weight.medium
  /// How many pixels a point the symbol is drawn in to find how large its ink is: finer than any screen.
  static let inkScale: CGFloat = 8
  /// The most a pixel's bytes may be, of 255, for it to be no part of the ink: under 1% cover, which no one sees on a
  /// tile. iOS 27.2 draws the Touch section's hand with a fringe at 1 of 255 along its right at the 20 and 24 point
  /// tiles, which put the hand 0.31 points left of centre when counted.
  static let inkFloor: UInt8 = 2
  /// The symbol's shadow: its blur and how far down it falls.
  static let glyphShadowBlur: CGFloat = 0.02
  static let glyphShadowDrop: CGFloat = 0.025
  /// The sheen from the top, and where it is gone.
  static let sheenEnd: CGFloat = 0.55
  /// The rim inside the edge: its width, at least the thinnest, where its light from the top is gone, and where its
  /// shade at the foot starts.
  static let rimShare: CGFloat = 0.03
  static let thinnestRim: CGFloat = 0.5
  static let rimLightEnd: CGFloat = 0.42
  static let rimShadeStart: CGFloat = 0.7
  /// The icon's shadow on its ground: its blur and how far down it falls.
  static let shadowBlur: CGFloat = 0.035
  static let shadowDrop: CGFloat = 0.02
}
