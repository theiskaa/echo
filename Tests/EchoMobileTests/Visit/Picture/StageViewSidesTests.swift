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
