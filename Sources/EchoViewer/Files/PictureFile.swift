import EchoLink
import EchoWire
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// One picture file copied on the other Mac, as Finder copies a screenshot or a photo, on a device that keeps files in
/// a folder of its own: the person copied it to paste the picture, so it comes as a copied picture does, onto the
/// clipboard, made a PNG here. One larger than what comes by itself, or among others, is a file like any other.
/// Nothing of the file reaches the clipboard unchecked: only a picture of a kind that goes, within what may be held
/// in memory, made afresh.
enum PictureFile {
  /// What became of a file that came as a picture.
  enum Made: Equatable {
    /// The picture, as a PNG made here.
    case png(Data)
    /// A picture larger than one is made here.
    case tooBig
    /// Not a picture of a kind that goes.
    case unreadable
  }

  /// The longest side made, in pixels. A bound, not a measurement.
  static let longestSide = 16_384
  /// The most a picture may take once decoded, at 4 bytes a pixel: 48 megapixels, an iPhone's largest photo. A bound,
  /// not a measurement, which keeps the picture, its PNG and the clipboard's copy within what iOS lets an app hold.
  static let decodedBudget = 192 << 20

  // The kinds of picture every app pastes, which ImageIO reads on a Mac, an iPhone and an iPad alike.
  private static let kinds: [UTType] = [.png, .jpeg, .heic, .heif, .gif, .tiff, .bmp, .webP]

  /// Whether a copy of files is one picture file: a single file, no larger than what comes by itself, named as a
  /// picture of a kind every app pastes.
  ///
  /// - Parameter offered: The offer.
  /// - Returns: Whether it is.
  static func isOne(_ offered: FilesOffered) -> Bool {
    guard offered.purpose == .pastedFiles, offered.items == 1, offered.bytes > 0, offered.bytes <= BringRule.most,
      let type = UTType(filenameExtension: URL(filePath: offered.name).pathExtension)
    else {
      return false
    }
    return goes(type)
  }

  /// Whether a picture this size is made here: both sides positive and no longer than ``longestSide``, its pixels
  /// within ``decodedBudget``.
  ///
  /// - Parameters:
  ///   - width: Its width, in pixels.
  ///   - height: Its height, in pixels.
  /// - Returns: Whether it is.
  static func fits(width: Int, height: Int) -> Bool {
    guard width > 0, height > 0, width <= longestSide, height <= longestSide else {
      return false
    }
    let (pixels, over) = width.multipliedReportingOverflow(by: height)
    let (bytes, overAgain) = pixels.multipliedReportingOverflow(by: 4)
    return !over && !overAgain && bytes <= decodedBudget
  }

  /// The picture a file shows, not always its first, made afresh as a PNG the right way up, as a photo is saved on its
  /// side with the turn it is shown at: only one of a kind that goes, as ImageIO reads it, whose size
  /// ``fits(width:height:)`` before it is decoded, and whose PNG is no larger than a picture held. Made afresh, what
  /// goes on the clipboard is always a PNG ImageIO wrote, whatever the file held around its picture.
  ///
  /// - Parameter bytes: The file's bytes.
  /// - Returns: What became of it.
  static func png(from bytes: Data) -> Made {
    guard let source = CGImageSourceCreateWithData(bytes as CFData, nil),
      CGImageSourceGetCount(source) > 0,
      let identifier = CGImageSourceGetType(source),
      let type = UTType(identifier as String),
      goes(type)
    else {
      return .unreadable
    }
    let shown = CGImageSourceGetPrimaryImageIndex(source)
    guard let properties = CGImageSourceCopyPropertiesAtIndex(source, shown, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return .unreadable
    }
    guard fits(width: width, height: height) else {
      return .tooBig
    }
    let whole: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    let made = NSMutableData()
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, shown, whole as CFDictionary),
      let destination = CGImageDestinationCreateWithData(made, UTType.png.identifier as CFString, 1, nil)
    else {
      return .unreadable
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
      return .unreadable
    }
    return UInt64(made.length) <= HeldPicture.longest ? .png(made as Data) : .tooBig
  }

  private static func goes(_ type: UTType) -> Bool {
    kinds.contains { type.conforms(to: $0) }
  }
}
