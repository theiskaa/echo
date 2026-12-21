#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewTurnTests {
    // An iPad's full window, upright and sideways.
    private let upright = CGSize(width: 820, height: 1180)
    private let sideways = CGSize(width: 1180, height: 820)
    // A Mac screen taller than wide, leaving no room for the trackpad under its picture in the upright window.
    private let tall = DisplayInfo.screen(1, width: 900, height: 1440)

    @Test(
      "a sideways iPad turned upright mid-drag, a tall Mac leaving no room for the pad, goes to Touch, lets up once"
    )
    func turnMidDragLetsUpOnce() throws {
      try ControlledStage.recording(PictureRoom(whole: sideways), display: tall) { stage, pane, sent in
        try #require(pane.input.touchMode == .trackpad)
        ControlledStage.drag(pane.input, at: CGPoint(x: 100, y: 100), in: CGSize(width: 1000, height: 625))
        try #require(pane.input.padHolds)
        pane.room(PictureRoom(whole: upright))
        stage.frame = CGRect(origin: .zero, size: upright)
        stage.update()
        stage.layoutIfNeeded()
        let ups = sent.all.filter { if case .click(let click) = $0 { !click.down } else { false } }
        #expect(pane.input.touchMode == .touch)
        #expect(!pane.input.padHolds)
        #expect(pane.input.padDeadline == nil)
        #expect(ups.count == 2)
      }
    }
  }
#endif
