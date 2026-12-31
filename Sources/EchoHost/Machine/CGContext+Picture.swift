import CoreGraphics

extension CGContext {
  /// Somewhere to draw a picture that goes to a viewer: sRGB, 8 bits a channel, what is drawn into it scaled well.
  ///
  /// - Parameters:
  ///   - width: Its pixels across.
  ///   - height: Its pixels down.
  ///   - alpha: What it keeps of what is clear.
  /// - Returns: The context; nil where it can't be made.
  static func forPicture(width: Int, height: Int, alpha: CGImageAlphaInfo) -> CGContext? {
    // Safe: with no data given Core Graphics allocates the buffer itself, and the picture drawn from it keeps it.
    let context = unsafe CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: alpha.rawValue
    )
    context?.interpolationQuality = .high
    return context
  }
}
