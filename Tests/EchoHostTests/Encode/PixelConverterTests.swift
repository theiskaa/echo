import CoreVideo
import Foundation
import Testing

@testable import EchoHost

struct PixelConverterTests {
  @Test("both encoders get video-range BT.709 with their own chroma sampling")
  func convertedPicture() throws {
    var made: CVPixelBuffer?
    let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
    CVPixelBufferCreate(nil, 128, 64, kCVPixelFormatType_32BGRA, attributes, &made)
    let source = try #require(made)
    try #require(CVPixelBufferLockBaseAddress(source, []) == kCVReturnSuccess)
    do {
      defer { CVPixelBufferUnlockBaseAddress(source, []) }
      let base = try #require(CVPixelBufferGetBaseAddress(source))
      let count = CVPixelBufferGetBytesPerRow(source) * 64 / MemoryLayout<UInt32>.size
      base.initializeMemory(as: UInt32.self, repeating: 0xFFFF_0000, count: count)
    }
    for (mode, format) in [
      (VideoMode.main420, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange),
      (VideoMode.main444, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange),
    ] {
      let converter = try #require(PixelConverter(width: 128, height: 64, mode: mode))
      let picture = try #require(converter.convert(source))
      #expect(CVPixelBufferGetPixelFormatType(picture) == format)
      try #require(CVPixelBufferLockBaseAddress(picture, .readOnly) == kCVReturnSuccess)
      defer { CVPixelBufferUnlockBaseAddress(picture, .readOnly) }
      let luma = try #require(CVPixelBufferGetBaseAddressOfPlane(picture, 0))
      // Red is 16 + 0.2126 × 219 in video-range BT.709, about 81 in BT.601.
      #expect((62...64).contains(Int(luma.load(as: UInt8.self))))
    }
  }
}
