import CoreGraphics
import EchoWire
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A small picture a shared Mac sent of what it named, read as what another Mac says is: only of the type it should be,
/// and no larger.
enum SentPicture {
  // The most pixels a side an icon has. Echo sends 72.
  private static let largestIcon = 256

  /// An app's icon, drawn into memory here rather than as it is first shown.
  ///
  /// - Parameter png: The bytes the Mac sent.
  /// - Returns: The icon; nil for none, or one that isn't what it should be.
  static func icon(from png: Data) -> CGImage? {
    let now = [kCGImageSourceShouldCacheImmediately: true]
    return image(from: png, type: .png, largest: largestIcon, now as CFDictionary)
  }

  /// A window's picture, kept as the bytes it came in and drawn as it shows: 64 windows' are 2 MB so, and 37 drawn.
  ///
  /// - Parameter jpeg: The bytes the Mac sent.
  /// - Returns: The picture; nil for none, or one that isn't what it should be.
  static func window(from jpeg: Data) -> CGImage? {
    let shown = [kCGImageSourceShouldCache: false]
    return image(from: jpeg, type: .jpeg, largest: Int(WindowPictureWanted.mostSide), shown as CFDictionary)
  }

  private static func image(from data: Data, type: UTType, largest: Int, _ options: CFDictionary) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      CGImageSourceGetType(source) == type.identifier as CFString,
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      max(width, height) <= largest
    else {
      return nil
    }
    return CGImageSourceCreateImageAtIndex(source, 0, options)
  }
}
