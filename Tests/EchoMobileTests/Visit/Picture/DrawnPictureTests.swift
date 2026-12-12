import CoreGraphics
import CoreVideo
import Testing

@testable import EchoMobile

struct DrawnPictureTests {
  @Test("handing over the picture last drawn converts nothing, says its generation and counts each picture drawn")
  func handsOverAsHeld() throws {
    let drawn = DrawnPicture()
    #expect(drawn.last().count == 0)
    #expect(drawn.last().picture == nil)
    let first = try Self.picture()
    let second = try Self.picture()
    drawn.drew(first, of: 1)
    #expect(drawn.last().picture === first)
    #expect(drawn.last().count == 1)
    drawn.drew(second, of: 1)
    drawn.drew(second, of: 2)
    let last = drawn.last()
    #expect(last.picture === second)
    #expect(last.image == nil)
    #expect(last.generation == 2)
    #expect(last.count == 3)
  }

  @Test("letting go of the picture keeps the count, so a picture drawn after is never taken for one seen before")
  func countOutlivesForgetting() throws {
    let drawn = DrawnPicture()
    drawn.drew(try Self.picture(), of: 1)
    drawn.drew(try Self.picture(), of: 1)
    drawn.forget()
    #expect(drawn.last().picture == nil)
    #expect(drawn.last().generation == nil)
    #expect(drawn.last().count == 2)
    drawn.drew(try Self.picture(), of: 2)
    #expect(drawn.last().count == 3)
  }

  // A small picture as the decoder hands one over.
  private static func picture() throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, nil, &made)
    return try #require(made)
  }
}
