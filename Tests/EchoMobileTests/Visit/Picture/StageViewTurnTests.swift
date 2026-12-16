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
    private let tall = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 1800,
      pixelHeight: 2880,
      pointWidth: 900,
      pointHeight: 1440
    )

    @Test(
      "a sideways iPad turned upright mid-drag, a tall Mac leaving no room for the pad, goes to Touch, lets up once"
    )
    func turnMidDragLetsUpOnce() throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        pane.room(PictureRoom(whole: sideways))
        pane.show(display: tall)
        pane.draw(.studio(.controlling))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: sideways)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        try #require(pane.input.touchMode == .trackpad)
        drag(pane.input)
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

    // A tap, then a touch that rests and moves: a drag, its button down.
    private func drag(_ input: StageInput) {
      let picture = CGSize(width: 1000, height: 625)
      let travel = PadTravel(picture: picture, display: picture, width: picture.width)
      let rests = Duration.milliseconds(200) + OneFinger.rest
      let at = CGPoint(x: 100, y: 100)
      input.fingerLanded(at: .zero)
      input.padLanded(FingerSample(point: at, time: .zero), stroke: .pointer(Click.primary), in: picture)
      _ = input.padLifted(FingerSample(point: at, time: .milliseconds(60)), cancelled: false, in: travel)
      input.fingerLanded(at: .milliseconds(200))
      input.padLanded(FingerSample(point: at, time: .milliseconds(200)), stroke: .pointer(Click.primary), in: picture)
      _ = input.padWoke(at: rests, in: travel)
      let moved = FingerSample(point: CGPoint(x: at.x + 20, y: at.y), time: rests + .milliseconds(16))
      _ = input.padMoved([moved], in: travel)
    }
  }
#endif
