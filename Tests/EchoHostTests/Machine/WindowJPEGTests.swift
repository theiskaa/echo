import AppKit
import EchoWire
import Testing

@testable import EchoHost

struct WindowJPEGTests {
  // A picture of a window whose pixel at a column and a row, from the top, is what `colour` says, as RGBA.
  private static func window(_ width: Int, _ height: Int, colour: (Int, Int) -> [UInt8]) throws -> CGImage {
    let bytes = (0..<height)
      .flatMap { row in
        (0..<width)
          .flatMap { colour($0, row) }
      }
    let provider = try #require(CGDataProvider(data: Data(bytes) as CFData))
    let image = CGImage(
      width: width,
      height: height,
      bitsPerComponent: 8,
      bitsPerPixel: 32,
      bytesPerRow: width * 4,
      space: try #require(CGColorSpace(name: CGColorSpace.sRGB)),
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: provider,
      decode: nil,
      shouldInterpolate: false,
      intent: .defaultIntent
    )
    return try #require(image)
  }

  @Test("the top of a window is kept, and its clear corner takes the colour of its top edge")
  func topAndCorner() throws {
    let window = try Self.window(64, 64) { column, row in
      switch row {
      case ..<16 where column < 16: [0, 0, 0, 0]
      case ..<32: [255, 0, 0, 255]
      default: [0, 0, 255, 255]
      }
    }
    let jpeg = try #require(WindowJPEG.made(of: window, keeping: 32))
    let read = try #require(NSBitmapImageRep(data: jpeg))
    #expect(read.pixelsWide == 64 && read.pixelsHigh == 32)
    for (column, row) in [(4, 4), (32, 4), (32, 28)] {
      let colour = try #require(read.colorAt(x: column, y: row))
      #expect(colour.redComponent > 0.9 && colour.blueComponent < 0.1)
    }
  }

  @Test("a picture too heavy at every quality goes smaller, and doesn't go where that is too heavy too")
  func heavy() throws {
    var state: UInt32 = 1
    let noise = { (_: Int, _: Int) -> [UInt8] in
      (0..<3)
        .map { _ in
          state = state &* 1_664_525 &+ 1_013_904_223
          return UInt8(state >> 24)
        } + [255]
    }
    let heavy = try #require(WindowJPEG.made(of: try Self.window(360, 300, colour: noise), keeping: 300))
    let read = try #require(NSBitmapImageRep(data: heavy))
    #expect(heavy.count <= WindowPicture.longest && read.pixelsWide == 240)
    #expect(WindowJPEG.made(of: try Self.window(1_000, 800, colour: noise), keeping: 800) == nil)
  }
}
