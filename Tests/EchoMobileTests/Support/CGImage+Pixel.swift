import CoreGraphics

extension CGImage {
  /// A picture of one pixel, made afresh at each call, so no test ever holds another's.
  ///
  /// - Returns: The picture; nil where it can't be made.
  static func pixel() -> CGImage? {
    CGContext(
      data: nil,
      width: 1,
      height: 1,
      bitsPerComponent: 8,
      bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )?
    .makeImage()
  }
}
