import CoreGraphics
import EchoWire

extension Region {
  /// The part of the display it is, as shares of the display across and down.
  package var shares: CGRect {
    CGRect(
      x: Pointer.share(x),
      y: Pointer.share(y),
      width: Pointer.share(width),
      height: Pointer.share(height)
    )
  }
}
