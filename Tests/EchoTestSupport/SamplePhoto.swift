import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A photo as a camera keeps one: a JPEG, two pixels wide and one high, its left pixel red and its right one blue,
/// stored turned on its side with an orientation that turns it upright.
public enum SamplePhoto {
  /// The photo's bytes: its pixels as stored are one wide and two high, red on top.
  public static let jpeg: Data = {
    let context = CGContext(
      data: nil,
      width: 1,
      height: 2,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )
    guard let context else {
      return Data()
    }
    // Drawn from the bottom up: blue below, red above.
    context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 1, width: 1, height: 1))
    let bytes = NSMutableData()
    guard let image = context.makeImage(),
      let destination = CGImageDestinationCreateWithData(bytes, UTType.jpeg.identifier as CFString, 1, nil)
    else {
      return Data()
    }
    // Upright once turned a quarter anticlockwise: two wide, red on the left.
    let properties: [CFString: Any] = [kCGImagePropertyOrientation: CGImagePropertyOrientation.left.rawValue]
    CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    return CGImageDestinationFinalize(destination) ? bytes as Data : Data()
  }()
}
