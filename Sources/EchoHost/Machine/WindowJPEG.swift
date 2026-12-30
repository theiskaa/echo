import AppKit
import EchoWire

/// A window's picture as the bytes that go to a viewer.
enum WindowJPEG {
  // Each way it is made in turn until one fits ``WindowPicture/longest``: the quality, then the size too. Of 14 drawn
  // windows at 1,070 by 577 pixels, the widest a phone asks for, the median took 48 KB at 0.65; at 520 by 280 all fit.
  private static let ways: [(quality: Double, size: CGFloat)] = [(0.65, 1), (0.45, 1), (0.3, 1), (0.3, 2.0 / 3)]

  /// Makes the picture of a window's top, no corner of it clear, as a JPEG has no clear: what the window leaves of its
  /// corners takes the colour in the middle of its top edge.
  ///
  /// - Parameters:
  ///   - window: The whole window.
  ///   - rows: The rows kept, from its top.
  /// - Returns: The JPEG; nil where none fits.
  static func made(of window: CGImage, keeping rows: Int) -> Data? {
    var drawn: (size: CGFloat, image: CGImage)?
    for way in ways {
      if drawn?.size != way.size {
        drawn = top(of: window, rows: rows, size: way.size)
          .map { (way.size, $0) }
      }
      guard let image = drawn?.image else {
        return nil
      }
      let jpeg = NSBitmapImageRep(cgImage: image)
        .representation(using: .jpeg, properties: [.compressionFactor: way.quality])
      if let jpeg, jpeg.count <= WindowPicture.longest {
        return jpeg
      }
    }
    return nil
  }

  private static func top(of window: CGImage, rows: Int, size: CGFloat) -> CGImage? {
    let width = max(1, Int(CGFloat(window.width) * size))
    let height = max(1, Int(CGFloat(rows) * size))
    // Safe: with no data given Core Graphics allocates the buffer itself, and the picture drawn from it keeps it.
    let context = unsafe CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )
    guard let context else {
      return nil
    }
    context.interpolationQuality = .high
    if let edge = window.cropping(to: CGRect(x: window.width / 2, y: 0, width: 1, height: 1)) {
      context.draw(edge, in: CGRect(x: 0, y: 0, width: width, height: height))
    }
    let whole = CGFloat(window.height) * size
    context.draw(window, in: CGRect(x: 0, y: CGFloat(height) - whole, width: CGFloat(width), height: whole))
    return context.makeImage()
  }
}
