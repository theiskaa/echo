import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneEndTests {
  private let builtIn = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )

  @Test("a first picture told only after the visit ended fades nothing in")
  func firstPictureAfterEndFadesNothing() async throws {
    let told = HeldTells()
    let pane = StagePane(
      clipboard: MobileClipboard(.empty),
      choice: { KeyboardChoice() },
      clock: ManualClock(),
      drawn: DrawnPicture(tell: told.hold)
    )
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    // Drawn on the render queue just before the visit ends: what it tells reaches the main actor only after.
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 8, frame: 1, qp: 22))
    #expect(told.count == 1)
    pane.end()
    told.deliver()
    #expect(pane.stills.cover.live == .shown)
  }
}
