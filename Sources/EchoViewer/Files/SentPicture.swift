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
    image(from: png, type: .png, largest: largestIcon)
  }

  /// A window's picture, drawn into memory here as an icon is: a phone's tile takes 0.7 ms to draw (measured on an M
  /// series Mac), so a card of eight would lose the first frame of its opening to it. 64 windows' take 37 MB so.
  ///
  /// - Parameter jpeg: The bytes the Mac sent.
  /// - Returns: The picture; nil for none, or one that isn't what it should be.
  static func window(from jpeg: Data) -> CGImage? {
    image(from: jpeg, type: .jpeg, largest: Int(WindowPictureWanted.mostSide))
  }

  private static func image(from data: Data, type: UTType, largest: Int) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      CGImageSourceGetType(source) == type.identifier as CFString,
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
