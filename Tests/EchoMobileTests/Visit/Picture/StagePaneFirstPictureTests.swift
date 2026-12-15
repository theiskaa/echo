import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneFirstPictureTests {
  private let builtIn = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  private let clock = ManualClock()

  @Test(
    "a part whose first picture doesn't draw in time asks the Mac for the picture again, a few times, then says so"
  )
  func firstPictureAskedAgain() async throws {
    let (pane, told, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    let asked = told.all.count
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    for again in 1...3 {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
      await eventually { told.all.count == asked + again }
    }
    #expect(lost.all.isEmpty)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.firstPictureWait)
    await eventually { lost.all.count == 1 }
    await settle()
    #expect(clock.sleeping == 0)
    #expect(told.all.count == asked + 3)
    #expect(told.all.last == told.all[asked - 1])
  }

  @Test("Try Again after no first picture drew waits for it afresh, and says so again if none draws, or shows it")
  func tryAgainWaitsAfresh() async throws {
    let (pane, _, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    for _ in 0...StagePane.firstPictureTries {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
    }
    await eventually { lost.all.count == 1 }
    pane.askAgain()
    for _ in 0...StagePane.firstPictureTries {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
    }
    await eventually { lost.all.count == 2 }
    pane.askAgain()
    let image = try #require(Self.image())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a new session while the first picture is awaited waits for it with every try again")
  func newSessionWaitsAfresh() async throws {
    let (pane, _, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    for _ in 1...StagePane.firstPictureTries {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
    }
    pane.newSession()
    for _ in 1...StagePane.firstPictureTries {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
    }
    await settle()
    #expect(lost.all.isEmpty)
  }

  @Test("a wait for the first picture spends no ask while what is told is held, and asks once the hold lets go")
  func heldWaitSpendsNoAsk() async throws {
    let (pane, told, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let asked = told.all.count
    pane.resizing(true)
    for _ in 1...5 {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
    }
    await eventually { clock.sleeping == 1 }
    #expect(told.all.count == asked)
    #expect(lost.all.isEmpty)
    pane.resizing(false)
    clock.advance(by: Motion.firstPictureWait)
    await eventually { told.all.count == asked + 1 }
  }

  @Test("a part whose first picture draws in time asks the Mac for nothing more")
  func firstPictureInTime() async throws {
    let (pane, told, _) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    let asked = told.all.count
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(try #require(Self.image()), PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    clock.advance(by: Motion.firstPictureWait)
    await settle()
    #expect(told.all.count == asked)
  }

  @Test("a display switched to says no picture drew in time while the Mac offers the one before again and again")
  func startOfferedAgainSpendsTheWait() async throws {
    let (pane, _, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    pane.drawn.drew(try #require(Self.image()), PictureTag(generation: 8, frame: 1, qp: 22))
    let studio = DisplayInfo(id: 2, name: "", pixelWidth: 2560, pixelHeight: 1440, pointWidth: 2560, pointHeight: 1440)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    for _ in 1...((StagePane.firstPictureTries + 1) * 2) {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait / 2)
      await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    }
    await eventually { lost.all.count == 1 }
  }

  @Test(
    "a display switched to whose picture the Mac doesn't start asks the Mac for it again, a few times, then says so"
  )
  func startAskedAgain() async throws {
    let (pane, told, lost) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    pane.drawn.drew(try #require(Self.image()), PictureTag(generation: 8, frame: 1, qp: 22))
    let studio = DisplayInfo(id: 2, name: "", pixelWidth: 2560, pixelHeight: 1440, pointWidth: 2560, pointHeight: 1440)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    let asked = told.all.count
    for again in 1...3 {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
      await eventually { told.all.count == asked + again }
    }
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.firstPictureWait)
    await eventually { lost.all.count == 1 }
    await settle()
    #expect(clock.sleeping == 0)
    #expect(pane.metalLayer.opacity == 0)
  }

  @Test(
    "a new size of the display shown, at the same shape, asks the Mac for its picture again and shows the next one drawn"
  )
  func newSizeShowsAgain() async throws {
    let (pane, told, _) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(Self.image())
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    let asked = told.all.count
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1309, pointWidth: 1008, pointHeight: 655)
    pane.show(display: scaled)
    #expect(pane.metalLayer.opacity == 0)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    #expect(told.all.count == asked + 1)
    // The picture of the size before, drawn again as the session redraws its newest, brings nothing back.
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await settle()
    #expect(pane.metalLayer.opacity == 0)
    // The Mac goes on with the same generation, as it does for the same size asked again.
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 2, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    // Another new size before the Mac starts anything new still waits for the generation it goes on with.
    pane.show(display: builtIn)
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 3, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a frame from before a new size of the display, landing late, brings nothing back, and a new one does")
  func lateFrameBeforeNewSize() async throws {
    let (pane, _, _) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(Self.image())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 2, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1309, pointWidth: 1008, pointHeight: 655)
    pane.show(display: scaled)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await settle()
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 3, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a frame drawn again after two new sizes in a row, with none drawn between, brings nothing back")
  func redrawAfterTwoNewSizes() async throws {
    let (pane, _, _) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(Self.image())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 3, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    pane.show(display: Self.scaled)
    pane.show(display: Self.wider)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 3, qp: 22))
    await settle()
    #expect(pane.metalLayer.opacity == 0)
    #expect(pane.drawn.now().tag == nil)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 4, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a reveal on its way as the display's size changes reveals nothing, and lets nothing land at a place")
  func revealOnItsWayAtNewSize() async throws {
    let (pane, _, _) = pane()
    pane.input.show(.controlling)
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(Self.image())
    // The frame lands, and its reveal waits for the main actor while the size changes.
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    pane.show(display: Self.scaled)
    await settle()
    #expect(pane.metalLayer.opacity == 0)
    #expect(pane.input.fence.awaits)
  }

  // The built-in display at a scaled resolution of the same shape.
  private static let scaled = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 2016,
    pixelHeight: 1309,
    pointWidth: 1008,
    pointHeight: 655
  )

  // The built-in display at a wider scaled resolution of the same shape.
  private static let wider = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 2560,
    pixelHeight: 1662,
    pointWidth: 1280,
    pointHeight: 831
  )

  // A pane over a visit, telling what it asks of the Mac, and each time it says no picture drew.
  private func pane() -> (StagePane, Recorder<Viewport>, Recorder<Bool>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    let told = Recorder<Viewport>()
    let lost = Recorder<Bool>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    events.noPicture = { lost.record(true) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    return (pane, told, lost)
  }

  // A picture of one pixel.
  private static func image() -> CGImage? {
    CGContext(
      data: nil,
      width: 1,
      height: 1,
      bitsPerComponent: 8,
      bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )?
    .makeImage()
  }
}
