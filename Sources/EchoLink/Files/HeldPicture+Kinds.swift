import Foundation
import ImageIO
import UniformTypeIdentifiers

// Pictures of any kind ImageIO reads: a photo goes as its own HEIC or JPEG, several times smaller than the PNG made of
// it, and is made a PNG only where the clipboard needs one.
extension HeldPicture {
  /// The name a picture goes by while it is sent: `name`, with the extension its bytes' kind takes, as a photo's HEIC;
  /// `name` as it is when the kind isn't known.
  ///
  /// - Parameters:
  ///   - name: The name, with an extension or none.
  ///   - bytes: The picture's bytes.
  /// - Returns: The name.
  public static func name(_ name: String, for bytes: Data) -> String {
    guard let source = CGImageSourceCreateWithData(bytes as CFData, nil), let identifier = CGImageSourceGetType(source),
      let ext = UTType(identifier as String)?.preferredFilenameExtension
    else {
      return name
    }
    return URL(filePath: name)
      .deletingPathExtension()
      .appendingPathExtension(ext)
      .lastPathComponent
  }

  /// A picture's bytes as a PNG, as the clipboard is told they are: a PNG as it came, a picture of another kind made
  /// one, upright as its orientation says; nil for bytes that are no picture.
  ///
  /// - Parameter bytes: The bytes that arrived.
  /// - Returns: The PNG's bytes.
  public static func png(from bytes: Data) -> Data? {
    if isPNG(bytes) {
      return bytes
    }
    guard let source = CGImageSourceCreateWithData(bytes as CFData, nil), CGImageSourceGetCount(source) > 0,
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return nil
    }
    // A thumbnail as large as the picture is the picture turned upright, which a plain read of it isn't.
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
      return nil
    }
    let png = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else {
      return nil
    }
    CGImageDestinationAddImage(destination, image, nil)
    return CGImageDestinationFinalize(destination) ? png as Data : nil
  }
}
