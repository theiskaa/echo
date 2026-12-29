import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The icon a shared Mac sent for one of its apps, read as what another Mac says is: only a PNG, and only a small one.
enum AppIconFile {
  // The most pixels a side. Echo sends 72.
  private static let largest = 256

  /// The icon, drawn into memory here rather than as it is first shown.
  ///
  /// - Parameter png: The bytes the Mac sent.
  /// - Returns: The icon; nil for none, or one that isn't what it should be.
  static func image(from png: Data) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(png as CFData, nil),
      CGImageSourceGetType(source) == UTType.png.identifier as CFString,
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      max(width, height) <= largest
    else {
      return nil
    }
    let now = [kCGImageSourceShouldCacheImmediately: true]
    return CGImageSourceCreateImageAtIndex(source, 0, now as CFDictionary)
  }
}
