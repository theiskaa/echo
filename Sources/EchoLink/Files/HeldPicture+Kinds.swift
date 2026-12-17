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

  /// The most pixels a picture made a PNG may have: a 48-megapixel photo's, whole, and its pixels held at once take
  /// about 200 MB.
  public static let mostPixels = 50_000_000
  /// The most bytes a PNG made of a picture may take.
  public static let mostPNGBytes = 256 << 20

  /// A picture's bytes as a PNG, as the clipboard is told they are: a PNG as it came, a picture of another kind made
  /// one of the picture it shows, upright as its orientation says; nil for bytes that are no picture, and for one with
  /// more pixels than `mostPixels`, read before any is, or whose PNG would take more than `mostBytes`.
  ///
  /// - Parameters:
  ///   - bytes: The bytes that arrived.
  ///   - mostPixels: The most pixels it may have; ``mostPixels`` unless said.
  ///   - mostBytes: The most bytes its PNG may take; ``mostPNGBytes`` unless said.
  /// - Returns: The PNG's bytes.
  public static func png(from bytes: Data, mostPixels: Int = mostPixels, mostBytes: Int = mostPNGBytes) -> Data? {
    if isPNG(bytes) {
      return bytes
    }
    guard let source = CGImageSourceCreateWithData(bytes as CFData, nil), CGImageSourceGetCount(source) > 0 else {
      return nil
    }
    let index = CGImageSourceGetPrimaryImageIndex(source)
    guard let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      width > 0, height > 0
    else {
      return nil
    }
    let (pixels, overflow) = width.multipliedReportingOverflow(by: height)
    guard !overflow, pixels <= mostPixels else {
      return nil
    }
    // A thumbnail as large as the picture is the picture turned upright, which a plain read of it isn't.
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else {
      return nil
    }
    let png = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else {
      return nil
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination), png.length <= mostBytes else {
      return nil
    }
    return png as Data
  }
}
