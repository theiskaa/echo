import CoreGraphics
import EchoFront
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

  @Test("a part whose first picture doesn't draw in time asks the Mac for the picture again, a few times at most")
  func firstPictureAskedAgain() async throws {
    let (pane, told, _) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    let asked = told.all.count
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    for again in 1...3 {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: Motion.firstPictureWait)
      await eventually { told.all.count == asked + again }
    }
    await settle()
    #expect(clock.sleeping == 0)
    #expect(told.all.last == told.all[asked - 1])
  }

  @Test("a part whose first picture draws in time asks the Mac for nothing more")
  func firstPictureInTime() async throws {
    let (pane, told, reveals) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    let asked = told.all.count
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    pane.drawn.drew(try #require(Self.image()), PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { reveals.all.count == 1 }
    clock.advance(by: Motion.firstPictureWait)
    await settle()
    #expect(told.all.count == asked)
  }

  @Test("a display switched to whose picture the Mac doesn't start asks the Mac for it again, a few times at most")
  func startAskedAgain() async throws {
    let (pane, told, _) = pane()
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
    await settle()
    #expect(clock.sleeping == 0)
    #expect(pane.metalLayer.opacity == 0)
  }

  @Test(
    "a new size of the display shown, at the same shape, asks the Mac for its picture again and shows the next one drawn"
  )
  func newSizeShowsAgain() async throws {
    let (pane, told, reveals) = pane()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 386, height: 251))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(Self.image())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { reveals.all.count == 1 }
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
    await eventually { reveals.all.count == 2 }
    #expect(pane.metalLayer.opacity == 1)
    // Another new size before the Mac starts anything new still waits for the generation it goes on with.
    pane.show(display: builtIn)
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 3, qp: 22))
    await eventually { reveals.all.count == 3 }
  }

  // A pane over a visit, its stills standing as the stage's view stands them, telling what it asks of the Mac and
  // counting each time its layer comes back.
  private func pane() -> (StagePane, Recorder<Viewport>, Recorder<Int>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    let told = Recorder<Viewport>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    let reveals = Recorder<Int>()
    pane.stage = .stills(of: pane, reveals: reveals)
    return (pane, told, reveals)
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
