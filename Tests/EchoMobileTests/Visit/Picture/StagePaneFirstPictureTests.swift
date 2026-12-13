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
