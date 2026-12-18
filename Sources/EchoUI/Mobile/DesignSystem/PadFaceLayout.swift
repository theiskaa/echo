import SwiftUI

/// The sizes of the trackpad's flat face under the picture: its shape, its border and its textures, each drawn into
/// one tile that repeats across the face.
enum PadFaceLayout {
  /// The pad's shape: the picture's corner, so the two read as one pair, edge over edge.
  static let shape = RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  /// The clear border round the face, as it is asked for.
  static let border: CGFloat = 1.25
  /// How wide the tile is that a texture repeats in: a whole number of each texture's steps, so no seam shows.
  static let tile: CGFloat = 48
  /// The dot grid: how far apart its dots are, and how wide each is.
  static let dotStep: CGFloat = 6
  static let dot: CGFloat = 1.2
  /// The diagonal lines: how far apart they are across, and how wide each is.
  static let lineStep: CGFloat = 4
  static let line: CGFloat = 0.5
  /// The etched specks: the cell each stands in, and the least and most of its width.
  static let speckStep: CGFloat = 3
  static let speckLeast: CGFloat = 0.6
  static let speckMost: CGFloat = 1.3
  /// How many scattered shares each speck takes: where across and down its cell, its width and its strength.
  static let speckShares = 4

  /// The border as a screen draws it: a whole number of its pixels, so no edge gets a half pixel the others don't and
  /// it is the same weight on all four sides.
  ///
  /// - Parameter scale: The screen's pixels for each point.
  /// - Returns: The border's width in points.
  static func border(at scale: CGFloat) -> CGFloat {
    let pixels = border * scale
    return max(pixels.rounded(), 1) / scale
  }
}
