import CoreGraphics

/// Stand-in pictures, as a sample draws them in place of a Mac's screen.
public enum StandInPicture {
  /// What making a stand-in picture can't do.
  public struct Unmade: Error {}

  /// One colour over a picture the size of a MacBook's display.
  ///
  /// - Returns: The picture.
  public static func macBook() throws(Unmade) -> CGImage {
    let context = CGContext(
      data: nil,
      width: 2880,
      height: 1800,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
    )
    guard let context else {
      throw Unmade()
    }
    context.setFillColor(red: 0.3, green: 0.3, blue: 0.8, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 2880, height: 1800))
    guard let image = context.makeImage() else {
      throw Unmade()
    }
    return image
  }
}
