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
        pane.zoomed(to: .zoomed(0.63), middle: CGPoint(x: 0.4, y: 0.4))
        stage.layoutIfNeeded()
        pane.room(PictureRoom(whole: glass, deck: pointing == .trackpad, fills: true))
        stage.frame = CGRect(origin: .zero, size: glass)
        stage.stand(at: stage.bounds)
        for zoom in [nil, 0.1, 1, 2] as [CGFloat?] {
          if let zoom {
            pane.zoomed(to: pane.allowed(.zoomed(zoom)), middle: CGPoint(x: 0.9, y: 0.9))
          }
          stage.setNeedsLayout()
          stage.layoutIfNeeded()
          #expect(stage.scroller.frame == stage.bounds)
          let picture = stage.convert(stage.canvas.bounds, from: stage.canvas)
          #expect(picture.contains(stage.bounds.insetBy(dx: 0.5, dy: 0.5)))
        }
      }
    }

    @Test("a finger in from the edge carries the sides with it, and as it lifts leaves them standing, with no click")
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
        #expect(pane.pull.side == nil && slid.all == [true])
        #expect(ControlledStage.clicks(sent).isEmpty)
      }
    }

    @Test("a finger the system takes on its way in leaves the sides where they were")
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

    @Test("a pinch that would leave full screen shows smaller before it is let go, and let go too early fills it again")
    func showsSmaller() throws {
      try swipe { stage, pane, _, _ in
        let pinch = HeldPinch(target: nil, action: nil)
        let high = CGPoint(x: Self.phone.width / 2, y: 200)
        let fills = shown(on: stage)
        #expect(stage.scroller.mask == nil)
        stage.mapStays()
        for spread in [1, 0.7] as [CGFloat] {
          pinch.spread = spread
          stage.zoom(pinch, about: high)
          pinch.phase = .changed
        }
        #expect(abs(shown(on: stage).height - fills.height * 0.88) < 0.5)
        #expect(abs(shown(on: stage).midY - stage.bounds.midY) < 0.5)
        #expect(!stage.card.isBare && stage.scroller.mask === stage.card.clip && !stage.map.shows)
        pinch.spread = 0.9
        stage.zoom(pinch, about: high)
        pinch.phase = .ended
        stage.zoom(pinch, about: high)
        #expect(shown(on: stage).height < fills.height && pane.restsFilling)
        stage.stepSettle(at: 0.01, after: .zero)
        stage.stepSettle(at: 10, after: 0.01)
        #expect(stage.zooming.isIdle && stage.card.isBare && stage.scroller.mask == nil && !stage.map.shows)
        let covers = shown(on: stage)
          .insetBy(dx: -0.5, dy: -0.5)
        #expect(covers.contains(stage.bounds))
      }
    }

    @Test("let go too early it goes on filling the glass as a finger lands, and a new pinch takes it from what shows")
    func landsOnItsWayBack() throws {
      try swipe { stage, _, _, _ in
        let middle = CGPoint(x: Self.phone.width / 2, y: Self.phone.height / 2)
        let pinch = HeldPinch(target: nil, action: nil)
        for (phase, spread) in [(.began, 1), (.changed, 0.82), (.ended, 0.82)]
          as [(UIGestureRecognizer.State, CGFloat)]
        {
          (pinch.phase, pinch.spread) = (phase, spread)
          stage.zoom(pinch, about: middle)
        }
        stage.stepSettle(at: 0.01, after: .zero)
        let before = shown(on: stage).height
        #expect(before < stage.bounds.height)
        stage.catchZoom()
        #expect(shown(on: stage).height == before && !stage.zooming.isIdle)
        let again = HeldPinch(target: nil, action: nil)
        stage.zoom(again, about: middle)
        #expect(abs(shown(on: stage).height - before) < 0.5)
        (again.phase, again.spread) = (.changed, 1.01)
        stage.zoom(again, about: middle)
        let larger = shown(on: stage).height
        #expect(larger > before && larger < stage.bounds.height)
      }
    }

    @Test("a pinch out of full screen is felt as letting go comes to leave, and again as it no longer does")
    func feltEachWay() throws {
      let heard = HapticsHeard()
      let clock = ManualClock()
      try swipe(clock: clock, haptics: heard.player) { stage, _, _, _ in
        let pinch = HeldPinch(target: nil, action: nil)
        let middle = CGPoint(x: stage.bounds.midX, y: stage.bounds.midY)
        for (spread, felt) in [(1, nil), (0.9, 0), (0.7, 1), (0.6, 0), (0.9, 1)] as [(CGFloat, Int?)] {
          pinch.spread = spread
          stage.zoom(pinch, about: middle)
          pinch.phase = .changed
          if let felt {
            #expect(heard.played.count == felt)
          }
          heard.forget()
          clock.advance(by: Haptics.least)
        }
      }
    }

    @Test("a scroll with ⌘ and one finger's zoom, which never leave full screen, leave none of the glass bare")
    func scrollsFill() throws {
      try swipe { stage, _, _, _ in
        let high = CGPoint(x: 200, y: 200)
        for zooms in [
          { stage.zoom(.began, scrolled: 200, about: high) },
          {
            stage.oneFingerZoom(.began, at: high)
            stage.oneFingerZoom(.changed, at: CGPoint(x: 200, y: 400))
          },
        ] {
          zooms()
          #expect(!stage.zooming.isIdle && !stage.zooming.isSmaller && stage.card.isBare)
          #expect(stage.card.frame == stage.bounds)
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

    // Where the picture shows on the stage, through the transform a zoom shows it by.
    private func shown(on stage: StageView) -> CGRect {
      let frame = PinchTransform.frame(
        under: CATransform3DGetAffineTransform(stage.canvas.layer.sublayerTransform),
        size: stage.canvas.bounds.size
      )
      return stage.convert(frame, from: stage.canvas)
    }

    private func swipe(
      clock: ManualClock = ManualClock(),
      haptics: HapticPlayer = .none,
      _ body: (StageView, StagePane, Recorder<Bool>, Recorder<InputMessage>) throws -> Void
    ) throws {
      let slid = Recorder<Bool>()
      let glass = PictureRoom(whole: Self.phone, fills: true)
      try ControlledStage.recording(
        glass,
        display: .retina15,
        clock: clock,
        haptics: haptics
      ) { stage, pane, sent in
        pane.events.slid = slid.record
        pane.swipe = .brings
        pane.pull.reach = [.leading: 80, .trailing: 80]
        try body(stage, pane, slid, sent)
      }
    }
  }
#endif
