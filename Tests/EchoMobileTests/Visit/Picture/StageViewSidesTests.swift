#if os(iOS)
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  /// Full screen on a real stage in a window: the picture over all of the glass, and one finger's swipe at its sides.
  @MainActor
  struct StageViewSidesTests {
    private nonisolated static let phone = CGSize(width: 402, height: 874)

    @Test(
      "in full screen nothing of the glass is bare, in each way of pointing",
      arguments: [
        phone, CGSize(width: 874, height: 402), CGSize(width: 466, height: 678), CGSize(width: 951, height: 669),
        CGSize(width: 669, height: 951), CGSize(width: 834, height: 1210), CGSize(width: 1376, height: 1032),
      ],
      [TouchMode.touch, .trackpad]
    )
    func covers(glass: CGSize, pointing: TouchMode) throws {
      let room = PictureRoom(whole: glass, fills: true)
      let controlled = ControlledStage(room: room, clock: ManualClock(), pointing: pointing)
      try controlled.run { stage, _ in
        let picture = stage.convert(stage.canvas.bounds, from: stage.canvas)
        let shown = stage.bounds.insetBy(dx: 0.5, dy: 0.5)
        #expect(picture.contains(shown))
      }
    }

    @Test(
      "a picture zoomed on its page fills the glass as full screen begins, and stays there at each zoom after",
      arguments: [TouchMode.touch, .trackpad]
    )
    func coversZoomed(pointing: TouchMode) throws {
      let glass = CGSize(width: 466, height: 678)
      let page = PictureRoom(whole: CGSize(width: 442, height: 560), row: 48, deck: pointing == .trackpad)
      let controlled = ControlledStage(room: page, clock: ManualClock(), pointing: pointing)
      try controlled.run { stage, pane in
        pane.take(.zoomed(0.63), middle: CGPoint(x: 0.4, y: 0.4))
        stage.layoutIfNeeded()
        pane.room(PictureRoom(whole: glass, deck: pointing == .trackpad, fills: true))
        stage.frame = CGRect(origin: .zero, size: glass)
        stage.stand(at: stage.bounds)
        for zoom in [nil, 0.1, 1, 2] as [CGFloat?] {
          if let zoom {
            pane.take(pane.allowed(.zoomed(zoom)), middle: CGPoint(x: 0.9, y: 0.9))
          }
          stage.setNeedsLayout()
          stage.layoutIfNeeded()
          #expect(stage.scroller.frame == stage.bounds)
          let picture = stage.convert(stage.canvas.bounds, from: stage.canvas)
          #expect(picture.contains(stage.bounds.insetBy(dx: 0.5, dy: 0.5)))
        }
      }
    }

    @Test("a finger in from the edge carries the side with it, and as it lifts leaves it standing, with no click")
    func slidesIn() throws {
      try swipe { stage, pane, slid, sent in
        let pan = SettlingPan(travel: CGPoint(x: -12, y: 0), velocity: .zero)
        pan.at = CGPoint(x: Self.phone.width - 17, y: 400)
        pan.phase = .began
        stage.sideSwiped(pan)
        #expect(pane.pull.side == .trailing && pane.pull.inward == 12)
        pan.phase = .changed
        pan.travel = CGPoint(x: -60, y: 0)
        stage.sideSwiped(pan)
        #expect(pane.pull.inward == 60 && slid.all.isEmpty)
        pan.phase = .ended
        stage.sideSwiped(pan)
        #expect(pane.pull.side == nil && slid.all == [.trailing])
        #expect(ControlledStage.clicks(sent).isEmpty)
      }
    }

    @Test("a finger the system takes on its way in leaves the side where it was")
    func taken() throws {
      try swipe { stage, pane, slid, _ in
        let pan = SettlingPan(travel: CGPoint(x: 60, y: 0), velocity: .zero)
        pan.at = CGPoint(x: 65, y: 400)
        pan.phase = .began
        stage.sideSwiped(pan)
        #expect(pane.pull.side == .leading)
        pan.phase = .cancelled
        stage.sideSwiped(pan)
        #expect(pane.pull.side == nil && slid.all.isEmpty)
      }
    }

    @Test("two fingers that pinch the filling picture smaller leave full screen as they lift, unless they spread again")
    func pinchesOut() throws {
      try swipe { stage, pane, _, _ in
        let left = Recorder<Bool>()
        pane.events.pinchedOut = { left.record(true) }
        for (last, leaves) in [(1, 0), (0.6, 1)] as [(CGFloat, Int)] {
          let pinch = HeldPinch(target: nil, action: nil)
          let middle = CGPoint(x: Self.phone.width / 2, y: Self.phone.height / 2)
          for spread in [1, 0.6, last] {
            pinch.spread = spread
            stage.zoom(pinch, about: middle)
            pinch.phase = .changed
          }
          pinch.phase = .ended
          stage.zoom(pinch, about: middle)
          #expect(left.all.count == leaves)
          stage.stopZoom()
        }
      }
    }

    @Test("in full screen the map says which part shows as the person moves it, at the glass's top middle")
    func maps() throws {
      try swipe { stage, _, _, _ in
        #expect(!stage.map.shows)
        stage.mapStays()
        stage.refreshMap()
        #expect(stage.map.shows && abs(stage.map.frame.midX - stage.bounds.midX) < 1)
      }
    }

    private func swipe(
      _ body: (StageView, StagePane, Recorder<StageStand.Side>, Recorder<InputMessage>) throws -> Void
    ) throws {
      let slid = Recorder<StageStand.Side>()
      let glass = PictureRoom(whole: Self.phone, fills: true)
      try ControlledStage.recording(glass, display: .retina15) { stage, pane, sent in
        pane.events.slid = { side, isOut in
          if isOut {
            slid.record(side)
          }
        }
        pane.swipes = FullScreenSwipes(leading: .slides(isOut: false), trailing: .slides(isOut: false))
        pane.pull.travel = [.leading: 80, .trailing: 80]
        try body(stage, pane, slid, sent)
      }
    }
  }
#endif
