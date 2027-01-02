import CoreVideo
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct FrameDecoderTests {
  @Test("an ordinary frame that fails takes the decoder with it, so the one key frame asked for next gets a new one")
  func startsAgain() throws {
    let key = Frame.picture()
    var decoder = FrameDecoder()
    let first = decoder.decode(key)
    try #require(first != nil)
    let broken = decoder.decode(try Self.ordinary(units: Data([0, 0, 0, 4, 2, 1, 0, 0])))
    #expect(broken == nil)
    // With no parameter sets of its own it decodes only where the decoder before it still stands.
    let stale = decoder.decode(try Self.ordinary(units: key.units))
    #expect(stale == nil)
    let next = decoder.decode(key)
    #expect(next != nil)
  }

  @Test("a viewer can switch from full colour to a frame made on the Intel Mac and back")
  func intelPicture() throws {
    // Body of a v5 key frame of a grey rectangle from the Mac Pro's HEVC Main encoder.
    let sample = """
      AQAAAAEAAAABHgEAAAAAAAAAAgAAAAAAAAADGABAAQwB//8BYAAAAwCwAAADAAADAF0XAkAjAEIBAQFgAAADALAAAAMA
      AAMAXaAKCAwfPiBe5FkUv/Ln8T+iBwBEAcBy8FMkAAAAH04BBRpHVkrcXExDP5TvxRE80UOoA+4AAO4CAGGoAIAAAACF
      KAGvBaYsmKSii+06uc8vC68AudOn+Yd6wfV7zGWcXMqT9aOkYBBqUvh2f0DEjdJ2HwhEJDpQsCGcWrAAKGA6AZcDYAAA
      ISByiUnDs06nA1s2NwYwF8Vh9Pq9hNJ4dHWEN744Sh0uXeAuU65wW/HRY/5Q4AAAAwAAAwAAAwAAAwAAAwAOmA==
      """
    let bytes = try #require(Data(base64Encoded: sample, options: .ignoreUnknownCharacters))
    let frame = try Frame.decode(kind: 1, body: bytes)
    var decoder = FrameDecoder()
    for picture in [Frame.picture(), frame, Frame.picture()] {
      let decoded = decoder.decode(picture)
      let buffer = try #require(decoded)
      #expect(CVPixelBufferGetWidth(buffer) == (picture == frame ? 320 : 64))
      #expect(CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange)
    }
  }

  @Test("the shared Mac's HEVC key frame keeps full colour on both planes of the surface Metal draws")
  func fullColour() throws {
    var decoder = FrameDecoder()
    let decoded = decoder.decode(.picture())
    let picture = try #require(decoded)
    #expect(CVPixelBufferGetIOSurface(picture) != nil)
    #expect(CVPixelBufferGetPixelFormatType(picture) == kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange)
    try #require(CVPixelBufferGetPlaneCount(picture) == 2)
    #expect(CVPixelBufferGetWidthOfPlane(picture, 1) == CVPixelBufferGetWidthOfPlane(picture, 0))
    #expect(CVPixelBufferGetHeightOfPlane(picture, 1) == CVPixelBufferGetHeightOfPlane(picture, 0))
  }

  private static func ordinary(units: Data) throws -> Frame {
    try #require(
      Frame(id: 2, generation: 1, flags: [], qp: 40, capturedAt: 1, encodedAt: 2, parameterSets: [], units: units)
    )
  }
}
