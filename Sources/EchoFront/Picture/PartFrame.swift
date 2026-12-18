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
    let place: (CGFloat) -> CGFloat = { snapped ? $0.rounded() : $0 }
    let left = place(share.minX * picture.width)
    let right = place(share.maxX * picture.width)
    let top = place(share.minY * picture.height)
    let bottom = place(share.maxY * picture.height)
    return CGRect(x: left, y: top, width: right - left, height: bottom - top)
  }
}
