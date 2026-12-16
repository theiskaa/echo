import CoreGraphics
import CoreVideo
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import QuartzCore
import Testing

@testable import EchoFront

@MainActor
struct LiveStillTests {
  // The picture's place in a phone's card, at three pixels a point.
  private let tile = CGSize(width: 288, height: 180)

  @Test("a still is made at once as it is first wanted")
  func madeAtOnce() async throws {
    let clock = ManualClock()
    let (drawn, still) = try showing(clock)
    #expect(still.layer.contents == nil)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    #expect(clock.now.duration(to: ManualClock().now) == .zero)
    #expect(drawn.last().count == 1)
  }

  @Test("no still is made while no new picture was drawn")
  func onlyOfNewPictures() async throws {
    let clock = ManualClock()
    let (drawn, still) = try showing(clock)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    let first = still.layer.contents as AnyObject?
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 1 }
    #expect(still.layer.contents as AnyObject? === first)
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    clock.advance(by: HomeLive.beat)
    await eventually { still.layer.contents as AnyObject? !== first }
    #expect(still.layer.contents != nil)
  }

  @Test("a picture that can't be made into a still leaves the last still in its tile, and a later one replaces it")
  func unmadeStillKeepsTheLast() async throws {
    let clock = ManualClock()
    let (drawn, still) = try showing(clock)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    let first = still.layer.contents as AnyObject?
    drawn.drew(try Self.unconvertible(), PictureTag(generation: 1, frame: 2, qp: 22))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 1 }
    #expect(still.layer.contents as AnyObject? === first)
    drawn.drew(try Self.decoded(), PictureTag(generation: 1, frame: 3, qp: 22))
    clock.advance(by: HomeLive.beat)
    await eventually { still.layer.contents as AnyObject? !== first }
    #expect(still.layer.contents != nil)
  }

  @Test("a still is no larger than its tile's pixels")
  func noLargerThanTile() async throws {
    let sample = try #require(await LiveStill.scaled(nil, sample: try StandInPicture.macBook(), to: tile))
    #expect(sample.width == 288)
    #expect(sample.height == 180)
    let picture = try Self.decoded()
    let decoded = try #require(await LiveStill.scaled(picture, sample: nil, to: tile))
    #expect(decoded.width == 288)
    #expect(decoded.height == 180)
  }

  @Test("a still fills its tile with the picture in its own shape, never bars beside it")
  func fillsTile() async throws {
    let picture = try Self.decoded()
    let still = try #require(await LiveStill.scaled(picture, sample: nil, to: tile))
    let pixels = try Self.pixels(of: still)
    // The picture is light all over, so a bar would show dark at an edge.
    for place in [0, 287, 288 * 90 + 144, 288 * 179, 288 * 180 - 1] {
      #expect(pixels[place * 4 + 1] > 150)
    }
  }

  @Test("no still is made and nothing is timed while none is wanted, and the last one stays")
  func heldWhileNotWanted() async throws {
    let clock = ManualClock()
    let (drawn, still) = try showing(clock)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    let first = still.layer.contents as AnyObject?
    still.want(.held)
    #expect(clock.sleeping == 0)
    #expect(still.beat == nil)
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    clock.advance(by: HomeLive.savingBeat)
    await settle()
    #expect(still.layer.contents as AnyObject? === first)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents as AnyObject? !== first }
  }

  @Test("the still goes once there is no picture to show, as while a message stands in its place")
  func goneWithoutPicture() async throws {
    let clock = ManualClock()
    let (_, still) = try showing(clock)
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    still.want(.gone)
    #expect(still.layer.contents == nil)
    #expect(clock.sleeping == 0)
  }

  @Test("where the picture shows every generation, a still is made of whichever was drawn last, and none once let go")
  func everyGeneration() async throws {
    let clock = ManualClock()
    let drawn = DrawnPicture()
    let still = LiveStill(of: drawn, clock: clock)
    still.showsEvery()
    still.fit(tile)
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 7, frame: 1, qp: 22))
    still.want(.fresh(every: HomeLive.beat))
    await eventually { still.layer.contents != nil }
    still.forget()
    #expect(still.layer.contents == nil)
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 1 }
    #expect(still.layer.contents == nil)
  }

  // A picture drawn, and a still of it with its tile laid out, which nothing has asked for yet.
  private func showing(_ clock: ManualClock) throws -> (DrawnPicture, LiveStill) {
    let drawn = DrawnPicture()
    let still = LiveStill(of: drawn, clock: clock)
    still.shows(1)
    drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    still.fit(tile)
    return (drawn, still)
  }

  // A picture in a format no still is made of, as one a decoder might hand over that can't be converted.
  private nonisolated static func unconvertible() throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_TwoComponent8, nil, &made)
    return try #require(made)
  }

  // A picture as the decoder hands one over, the size of a 5K display, wider for its height than the tile, light all
  // over.
  private nonisolated static func decoded() throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, 5120, 2880, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, nil, &made)
    let picture = try #require(made)
    CVPixelBufferLockBaseAddress(picture, [])
    defer { CVPixelBufferUnlockBaseAddress(picture, []) }
    for (plane, value) in [(0, Int32(200)), (1, Int32(128))] {
      let rows = CVPixelBufferGetHeightOfPlane(picture, plane)
      let bytes = CVPixelBufferGetBytesPerRowOfPlane(picture, plane)
      memset(CVPixelBufferGetBaseAddressOfPlane(picture, plane), value, rows * bytes)
    }
    return picture
  }

  // The still's pixels, four bytes each, row by row.
  private static func pixels(of image: CGImage) throws -> [UInt8] {
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    try bytes.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress,
          width: image.width,
          height: image.height,
          bitsPerComponent: 8,
          bytesPerRow: image.width * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )
      )
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return bytes
  }
}
