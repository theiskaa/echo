#if os(iOS)
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import UIKit

  @testable import EchoMobile

  /// Studio controlled at Fit, its picture drawn, on a stage the size of `room`, in a window of the test's own: each
  /// run makes its pane, stage and window afresh, times the pane's waits on `clock`, and its refreshes too, the
  /// refreshes' clock reading the seconds `clock` has moved since the run began, never the device's; and it hides the
  /// window and lets all of it go as the run returns, so nothing one run made is left for another.
  @MainActor
  struct ControlledStage {
    /// The room the picture has, whose whole the stage takes.
    var room: PictureRoom
    /// What the pane's waits and the stage's refreshes are timed on.
    var clock: ManualClock
    /// How fingers point on it.
    var pointing = TouchMode.touch
    /// The kind of device it runs on.
    var device = DeviceKind.iPhone

    /// Runs `body` on a stage made for it, laid out in its room.
    ///
    /// - Parameter body: What the test does with the stage and its pane, without waiting.
    /// - Returns: What `body` returns.
    /// - Throws: What `body` throws, or an issue when there is no window to show the stage in.
    func run<Result>(_ body: (StageView, StagePane) throws -> Result) throws -> Result {
      try UIWindow.test { window in
        let start = clock.now
        let pane = StageSample.pane(
          pointing: pointing,
          shape: nil,
          device: device,
          clock: clock,
          refreshTime: { [clock] in start.duration(to: clock.now) / .seconds(1) }
        )
        pane.room(room)
        return try window.withStage(pane, size: room.whole) { stage in
          stage.update()
          stage.layoutIfNeeded()
          pane.wholeFirst.drew(nil)
          return try body(stage, pane)
        }
      }
    }

    static func recording(
      _ room: PictureRoom,
      display: DisplayInfo,
      clock: ManualClock = ManualClock(),
      haptics: HapticPlayer = .none,
      configure: (StagePane) -> Void = { _ in },
      _ body: (StageView, StagePane, Recorder<InputMessage>) throws -> Void
    ) throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(
          clipboard: MobileClipboard(.empty),
          choice: { KeyboardChoice() },
          clock: clock,
          hapticPlayer: haptics,
          playsHaptics: { true }
        )
        configure(pane)
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        pane.room(room)
        pane.show(display: display)
        pane.draw(.studio(.controlling))
        try window.withStage(pane, size: room.whole) { stage in
          stage.update()
          stage.layoutIfNeeded()
          try body(stage, pane, sent)
        }
      }
    }

    // A tap on the pad, then a touch there that rests and moves: a drag, its button down.
    static func drag(_ input: StageInput, at point: CGPoint, in picture: CGSize) {
      let rests = Duration.milliseconds(200) + OneFinger.rest
      input.fingerLanded(at: .zero)
      input.padLanded(FingerSample(point: point, time: .zero), stroke: .pointer(Click.primary), in: picture)
      _ = input.padLifted(FingerSample(point: point, time: .milliseconds(60)), cancelled: false, in: travel(picture))
      input.fingerLanded(at: .milliseconds(200))
      let again = FingerSample(point: point, time: .milliseconds(200))
      input.padLanded(again, stroke: .pointer(Click.primary), in: picture)
      _ = input.padWoke(at: rests, in: travel(picture))
      let moved = FingerSample(point: CGPoint(x: point.x + 20, y: point.y), time: rests + .milliseconds(16))
      _ = input.padMoved([moved], in: travel(picture))
    }

    // One finger on the picture sliding right, steadily, then lifted.
    static func slide(_ input: StageInput, stage: StageView, from point: CGPoint, by distance: CGFloat) {
      let stroke = stage.stroke(landedAt: point)
      let picture = stage.canvas.bounds.size
      input.fingerLanded(at: .zero, stroke: stroke)
      input.padLanded(FingerSample(point: point, time: .zero), stroke: stroke, in: picture)
      let counted = 1...6
      let steps = counted.map { step in
        let x = point.x + distance * CGFloat(step) / 6
        return FingerSample(point: CGPoint(x: x, y: point.y), time: .milliseconds(step * 16))
      }
      _ = input.padMoved(steps, in: travel(picture))
      let end = CGPoint(x: point.x + distance, y: point.y)
      _ = input.padLifted(FingerSample(point: end, time: .milliseconds(120)), cancelled: false, in: travel(picture))
    }

    static func travel(_ picture: CGSize) -> PadTravel {
      PadTravel(picture: picture, display: picture, width: picture.width)
    }

    static func clicks(_ sent: Recorder<InputMessage>) -> [Click] {
      sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    }

    static func moves(_ sent: Recorder<InputMessage>) -> [Pointer] {
      sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    }
  }
#endif
