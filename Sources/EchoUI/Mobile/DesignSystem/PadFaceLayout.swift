import SwiftUI

/// The sizes of the trackpad's flat face under the picture: its shape and its border.
enum PadFaceLayout {
  /// The pad's shape: the picture's corner, so the two read as one pair, edge over edge.
  static let shape = RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  /// The clear border round the face, as it is asked for.
  static let border: CGFloat = 1.25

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
