import CoreGraphics
import EchoWire

/// Where a part of the display stands over the whole picture, in the picture's pixels from its top left: one rule for
/// the layer the pictures are drawn in and for every still, on every screen. While a zoom moves, the part's edges are
/// its own, unrounded, so the layer and the stills scale with the picture as one; at rest each edge stands on the
/// nearest whole pixel, once, where a part asked on the picture's whole pixels already is. Pure.
package enum PartFrame {
  /// The part's frame.
  ///
  /// - Parameters:
  ///   - region: The part; nil for all of the display.
  ///   - picture: The whole picture's size, in pixels.
  ///   - snapped: Whether its edges stand on whole pixels, as at rest.
  /// - Returns: The frame, in the picture's pixels from its top left.
  package static func pixels(_ region: Region?, in picture: CGSize, snapped: Bool) -> CGRect {
    let share = PictureParts.share(region)
    let edges = [share.minX * picture.width, share.maxX * picture.width, share.minY * picture.height, share.maxY * picture.height]
      .map { snapped ? $0.rounded() : $0 }
    return CGRect(x: edges[0], y: edges[2], width: edges[1] - edges[0], height: edges[3] - edges[2])
  }
}
