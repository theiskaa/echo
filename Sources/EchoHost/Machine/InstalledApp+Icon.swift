import AppKit

extension InstalledApp {
  // The pixels a side an icon goes in: the 24 points a row holds it in, on a screen of 3 pixels to a point.
  private static let side = 72

  /// An app's icon as Finder shows it, as a PNG. HEIC is a fifth of the size, but took 31 ms an icon on macOS 27.0 to
  /// a PNG's 0.3, on the encoder the picture needs. The first draw of an icon took 8 ms, median of 113 apps.
  ///
  /// - Parameter app: Where the app is.
  /// - Returns: The PNG; nil where it can't be drawn.
  static func icon(of app: URL) -> Data? {
    // Safe: with no data given Core Graphics allocates the buffer itself, and the picture drawn from it keeps it.
    let context = unsafe CGContext(
      data: nil,
      width: side,
      height: side,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    guard let context else {
      return nil
    }
    context.interpolationQuality = .high
    let whole = CGRect(x: 0, y: 0, width: side, height: side)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    NSWorkspace.shared.icon(forFile: app.path(percentEncoded: false))
      .draw(in: whole)
    NSGraphicsContext.restoreGraphicsState()
    return context.makeImage()
      .map(NSBitmapImageRep.init)?
      .representation(using: .png, properties: [:])
  }
}
