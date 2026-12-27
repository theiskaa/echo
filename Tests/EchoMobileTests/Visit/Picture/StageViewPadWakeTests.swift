#if os(iOS)
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  /// The one wake the trackpad's stroke waits on, on a real stage, with its wait and the touches' clock both the
  /// test's.
  @Suite(.timeLimit(.minutes(1)))
  @MainActor
  struct StageViewPadWakeTests {
    @Test("a drag left alone comes up as its grace ends: a wake that came too soon comes again, and then no more")
    func graceEnds() async throws {
      let clock = ManualClock()
      let sent = Told<InputMessage>()
      // The touches' clock, in seconds: halves of halves, which a Double holds exactly.
      var time = 0.5
      let pane = StagePane(
        clipboard: MobileClipboard(.empty),
        choice: { KeyboardChoice() },
        clock: clock,
        refreshTime: { time }
      )
      pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
      pane.input.keyChanged(true, for: pane)
      pane.input.activeChanged(true)
      let room = CGSize(width: 402, height: 874)
      pane.room(PictureRoom(whole: room, deck: true))
      pane.show(display: .retina15)
      pane.draw(.studio(.controlling))
      let window = try UIWindow.alone()
      let stage = StageView(pane: pane)
      stage.frame = CGRect(origin: .zero, size: room)
      window.addSubview(stage)
      window.isHidden = false
      defer { window.isHidden = true }
      stage.update()
      stage.layoutIfNeeded()
      let at = CGPoint(x: room.width / 2, y: room.height / 2)
      ControlledStage.drag(pane.input, at: at, in: stage.canvas.bounds.size)
      try #require(pane.input.padHolds)

      let finger = ObjectIdentifier(stage)
      stage.fingers.lead = finger
      stage.padEnded(finger, FingerSample(point: at, time: .seconds(time)), cancelled: false)
      await clock.until(asleep: PadDrag.grace)
      time = 0.75
      clock.advance(by: PadDrag.grace)
      let left = Duration.seconds(0.5) + PadDrag.grace - .seconds(time)
      await clock.until(asleep: left)
      #expect(pane.input.padHolds)
      time = 0.875
      clock.advance(by: left)
      await sent.until { Self.ups(sent) == 2 }
      #expect(!pane.input.padHolds)
      #expect(stage.padWake == nil)
    }

    // How often the button came up: once for the tap before the drag, and once for the drag.
    private nonisolated static func ups(_ sent: Told<InputMessage>) -> Int {
      sent.all.count { if case .click(let click) = $0 { !click.down } else { false } }
    }
  }
#endif
