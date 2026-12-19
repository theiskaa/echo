import CoreGraphics
import CoreVideo
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import QuartzCore
import Testing

@testable import EchoMobile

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
    drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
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
    let sample = try #require(await LiveStill.scaled(nil, sample: try Self.sample(), to: tile))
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
    drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    clock.advance(by: HomeLive.savingBeat)
    // Nothing is making a still, so none can land.
    #expect(still.making == nil)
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

  @Test("the still goes as the visit ends")
  func goesWithVisit() async throws {
    let pane = try await paneShowing(ManualClock())
    pane.end()
    #expect(pane.still.layer.contents == nil)
    // No picture is kept to make one of, so none can land.
    #expect(pane.drawn.last().picture == nil)
    #expect(pane.drawn.last().image == nil)
  }

  @Test("the still's layer is empty once the scene's hide step has run")
  func emptyOnceHidden() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.hide(true)
    #expect(pane.still.layer.contents == nil)
    #expect(pane.metalLayer.isHidden)
    #expect(clock.sleeping == 0)
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    clock.advance(by: HomeLive.beat)
    #expect(pane.still.making == nil)
    #expect(pane.still.layer.contents == nil)
    pane.hide(false)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("back from the background while the visit reconnects the Mac's icon stays until the picture is live again")
  func noStillOfPausedPictureAfterHiding() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.still.want(HomeLive(cardInSight: true, sceneActive: true, picture: .paused).still)
    #expect(pane.still.layer.contents != nil)
    pane.hide(true)
    pane.hide(false)
    #expect(pane.still.making == nil)
    #expect(pane.still.layer.contents == nil)
    #expect(clock.sleeping == 0)
    pane.still.want(HomeLive(cardInSight: true, sceneActive: true, picture: .live).still)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a still being made as the scene hides never lands")
  func madeAcrossHideDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.hide(true)
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("a still being made as the visit ends never lands")
  func madeAcrossEndDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.end()
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("a still being made as another display is chosen never lands")
  func madeAcrossDisplayDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.show(display: Self.display(2))
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("the still goes as another display shows")
  func goesWithDisplay() async throws {
    let pane = try await paneShowing(ManualClock())
    pane.show(display: Self.display(1))
    #expect(pane.still.layer.contents != nil)
    pane.show(display: Self.display(2))
    #expect(pane.still.layer.contents == nil)
    #expect(pane.drawn.last().image == nil)
  }

  @Test("a new size of the display shown makes a still again of the generation the Mac goes on with")
  func newSizeKeepsGeneration() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1260, pointWidth: 1008, pointHeight: 630)
    pane.show(display: scaled)
    #expect(pane.still.layer.contents == nil)
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 2, qp: 22))
    // The still's beat alone: the first picture of the new size took the wait for it away.
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HomeLive.beat)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a picture of the display before, drawn late, makes no still, and the new display's first one does")
  func lateFrameOfDisplayBeforeSkipped() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.show(display: Self.display(2))
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    // The still's beat, and the wait for the Mac to start the display.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
    await pane.started(StreamStarted(generation: 2, display: 2, width: 2880, height: 1800))
    clock.advance(by: HomeLive.beat)
    // The still's beat, and the new generation's wait for its first picture.
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 2, frame: 1, qp: 22))
    clock.advance(by: HomeLive.beat)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a generation of the display before that starts after another is chosen makes no still")
  func generationOfDisplayBeforeSkipped() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.show(display: Self.display(2))
    await pane.started(StreamStarted(generation: 2, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 2, frame: 1, qp: 22))
    // The still's beat, and the wait for the Mac to start the display.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
  }

  // A picture drawn, and a still of it with its tile laid out, which nothing has asked for yet.
  private func showing(_ clock: ManualClock) throws -> (DrawnPicture, LiveStill) {
    let drawn = DrawnPicture()
    let still = LiveStill(of: drawn, clock: clock)
    still.shows(1)
    drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    still.fit(tile)
    return (drawn, still)
  }

  // A pane in a visit that shows the first display, a picture drawn, whose still is wanted and made.
  private func paneShowing(_ clock: ManualClock) async throws -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: Self.display(1))
    await pane.started(StreamStarted(generation: 1, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    pane.still.fit(tile)
    pane.still.want(.fresh(every: HomeLive.beat))
    await eventually { pane.still.layer.contents != nil }
    return pane
  }

  // A pane in a visit that shows the first display, whose first still is being made off the main actor, and what
  // makes it: the test holds the main actor, so the still can't land before the test's next step.
  private func paneMaking() async throws -> (StagePane, Task<Void, Never>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: Self.display(1))
    await pane.started(StreamStarted(generation: 1, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try Self.sample(), PictureTag(generation: 1, frame: 1, qp: 22))
    pane.still.fit(tile)
    pane.still.want(.fresh(every: HomeLive.beat))
    let making = try #require(pane.still.making)
    await Task.yield()
    return (pane, making)
  }

  private static func display(_ id: UInt32) -> DisplayInfo {
    DisplayInfo(id: id, name: "", pixelWidth: 2880, pixelHeight: 1800, pointWidth: 1440, pointHeight: 900)
  }

  // A stand-in picture as a sample draws one, the size of a MacBook's display.
  private static func sample() throws -> CGImage {
    let context = try #require(
      CGContext(
        data: nil,
        width: 2880,
        height: 1800,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
      )
    )
    context.setFillColor(red: 0.3, green: 0.3, blue: 0.8, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: 2880, height: 1800))
    return try #require(context.makeImage())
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
