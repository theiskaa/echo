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
struct StagePaneEndTests {
  private let builtIn = DisplayInfo.retina14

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

  @Test("a zoomed picture whose page slides away stands as it did till the page is gone, and never for the next visit")
  func slidesAwayAsItStood() {
    let goes: [(StagePane) -> Void] = [
      { $0.slidesAway = false },
      { $0.begin(VisitInput(clipboard: .empty, send: { _ in })) },
    ]
    for go in goes {
      let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
      pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
      pane.room(PictureRoom(whole: CGSize(width: 386, height: 700)))
      pane.show(display: builtIn)
      pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.25, y: 0.5))
      let (shape, standing) = (pane.shape, pane.standing)
      pane.slidesAway = true
      pane.end()
      #expect(shape != nil && pane.shape == shape)
      #expect(pane.zoom == .zoomed(1))
      #expect(standing != nil && pane.standing == standing)
      go(pane)
      #expect(pane.shape == nil)
      #expect(pane.zoom == .fit)
      #expect(pane.standing == nil)
    }
  }
}
