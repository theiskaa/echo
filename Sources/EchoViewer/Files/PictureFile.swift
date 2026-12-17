import EchoLink
import EchoWire
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// One picture file copied on the other Mac, as Finder copies a screenshot or a photo, on a device that keeps files in
/// a folder of its own: the person copied it to paste the picture, so it comes as a copied picture does, by itself and
/// onto the clipboard, made a PNG here. One larger than what comes by itself, or among others, is a file like any
/// other.
enum PictureFile {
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
    return kinds.contains { type.conforms(to: $0) }
  }

  /// The picture a file holds as PNG: as it came when it is one, else made from it, the right way up, as a photo is
  /// saved on its side with the turn it is shown at.
  ///
  /// - Parameter bytes: The file's bytes.
  /// - Returns: The PNG; nil when the bytes aren't a picture ImageIO reads.
  static func png(_ bytes: Data) -> Data? {
    if HeldPicture.isPNG(bytes) {
      return bytes
    }
    guard let source = CGImageSourceCreateWithData(bytes as CFData, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return nil
    }
    let whole: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    let made = NSMutableData()
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, whole as CFDictionary),
      let destination = CGImageDestinationCreateWithData(made, UTType.png.identifier as CFString, 1, nil)
    else {
      return nil
    }
    CGImageDestinationAddImage(destination, image, nil)
    return CGImageDestinationFinalize(destination) ? made as Data : nil
  }
}
