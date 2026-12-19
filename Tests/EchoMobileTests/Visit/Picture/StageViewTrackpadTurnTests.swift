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

  /// A device in Trackpad mode turned with a finger on its picture, on a real stage in a window: the way to point
  /// stays, the stroke keeps what it landed as, and the touch the system cancels as the screen turns ends it cleanly.
  /// An iPad turns as an iPhone does, whether the person chose Trackpad or left it to Echo with Automatically.
  @MainActor
  struct StageViewTrackpadTurnTests {
    // A device's picture room upright and turned, beside the rail where it stands there, and the way to point chosen
    // in Settings, nil for Automatically.
    private struct Turn {
      var name: String
      var upright: CGSize
      var sideways: CGSize
      var rail: StageStand.Side?
      var preferred: TouchMode? = .trackpad
    }

    private static let turns = [
      Turn(name: "iPad", upright: CGSize(width: 820, height: 1180), sideways: CGSize(width: 1180, height: 820)),
      Turn(
        name: "iPad, Automatically",
        upright: CGSize(width: 820, height: 1180),
        sideways: CGSize(width: 1180, height: 820),
        preferred: nil
      ),
      Turn(
        name: "iPhone",
        upright: CGSize(width: 402, height: 874),
        sideways: CGSize(width: 760, height: 390),
        rail: .leading
      ),
    ]
    private let studio = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 2880,
      pixelHeight: 1800,
      pointWidth: 1440,
      pointHeight: 900
    )

    @Test("a finger on the picture as the device turns keeps its stroke, and its cancelled touch sends nothing more")
    func turnMidStroke() throws {
      for turn in Self.turns {
        try onStage(turn) { stage, pane, sent in
          let input = pane.input
          let point = try middle(of: stage)
          let stroke = stage.stroke(landedAt: point)
          let picture = stage.canvas.bounds.size
          input.fingerLanded(at: .zero, stroke: stroke)
          input.padLanded(FingerSample(point: point, time: .zero), stroke: stroke, in: picture)
          let moved = FingerSample(point: CGPoint(x: point.x + 3, y: point.y), time: .milliseconds(16))
          _ = input.padMoved([moved], in: travel(picture))
          let before = sent.all.count
          turned(stage, pane, to: turn.sideways, rail: turn.rail)
          #expect(input.touchMode == .trackpad, "\(turn.name)")
          let turnedPicture = stage.canvas.bounds.size
          let late = FingerSample(point: point, time: .milliseconds(80))
          _ = input.padLifted(late, cancelled: true, in: travel(turnedPicture))
          #expect(sent.all.count == before, "\(turn.name)")
          #expect(!input.padHolds, "\(turn.name)")
          #expect(input.padDeadline == nil, "\(turn.name)")
        }
      }
    }

    @Test("a drag held on the pad as the device turns comes up once, at the pointer, as its touch is cancelled")
    func turnMidDrag() throws {
      for turn in Self.turns {
        try onStage(turn) { stage, pane, sent in
          let input = pane.input
          let pad = try #require(stage.pad)
          let at = CGPoint(x: pad.midX, y: pad.midY)
          let picture = stage.canvas.bounds.size
          drag(input, at: at, in: picture)
          try #require(input.padHolds)
          let upsBefore = ups(sent).count
          turned(stage, pane, to: turn.sideways, rail: turn.rail)
          #expect(input.padHolds, "\(turn.name)")
          let lift = FingerSample(point: at, time: .seconds(1))
          _ = input.padLifted(lift, cancelled: true, in: travel(stage.canvas.bounds.size))
          #expect(ups(sent).count == upsBefore + 1, "\(turn.name)")
          #expect(!input.padHolds, "\(turn.name)")
        }
      }
    }

    @Test("once turned sideways, a slide on the picture moves the pointer by its travel and its corner right-clicks")
    func turnedPictureIsPad() throws {
      for turn in Self.turns {
        try onStage(turn) { stage, pane, sent in
          turned(stage, pane, to: turn.sideways, rail: turn.rail)
          let input = pane.input
          let shown = stage.scroller.frame.intersection(stage.bounds)
          let start = CGPoint(x: shown.minX + shown.width / 4, y: shown.midY)
          let picture = stage.canvas.bounds.size
          let before = input.pointerPoint(in: picture)
          slide(input, stage: stage, from: start, by: 30)
          let moved = try #require(moves(sent).last)
          let across = Pointer.share(moved.x) * picture.width
          #expect(across > before.x, "\(turn.name)")
          #expect(abs(across - stage.convert(start, to: stage.canvas).x) > 40, "\(turn.name)")
          let corner = CGPoint(x: shown.maxX - 4, y: shown.maxY - 4)
          #expect(stage.stroke(landedAt: corner) == .pointer(Click.secondary), "\(turn.name)")
          #expect(clicks(sent).isEmpty, "\(turn.name)")
        }
      }
    }

    // A controlled stage upright, fingers pointing in Trackpad mode as the person chose in Settings or as Automatically
    // says, the Mac's picture at Fit where its card stands and the trackpad's deck under it.
    private func onStage(
      _ turn: Turn,
      _ body: (StageView, StagePane, Recorder<InputMessage>) throws -> Void
    ) throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.preferred = { turn.preferred }
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        pane.room(PictureRoom(whole: turn.upright, deck: true))
        pane.show(display: studio)
        pane.draw(.studio(.controlling))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: turn.upright)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        stage.stand(at: pane.stands(at: .fit)?.frame)
        try #require(pane.input.touchMode == .trackpad)
        try body(stage, pane, sent)
      }
    }

    // The device turned: its room is the one held sideways, beside the rail where one stands.
    private func turned(_ stage: StageView, _ pane: StagePane, to whole: CGSize, rail: StageStand.Side?) {
      pane.room(PictureRoom(whole: whole, rail: rail, deck: true))
      stage.frame = CGRect(origin: .zero, size: whole)
      stage.update()
      stage.layoutIfNeeded()
      stage.stand(at: pane.stands(at: .fit)?.frame)
    }

    // The middle of what shows of the picture, on the stage.
    private func middle(of stage: StageView) throws -> CGPoint {
      let picture = stage.scroller.frame.intersection(stage.bounds)
      try #require(picture.width > 0 && picture.height > 0)
      return CGPoint(x: picture.midX, y: picture.midY)
    }

    // A tap on the pad, then a touch there that rests and moves: a drag, its button down.
    private func drag(_ input: StageInput, at point: CGPoint, in picture: CGSize) {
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
    private func slide(_ input: StageInput, stage: StageView, from point: CGPoint, by distance: CGFloat) {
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

    private func travel(_ picture: CGSize) -> PadTravel {
      PadTravel(picture: picture, display: picture, width: picture.width)
    }

    private func clicks(_ sent: Recorder<InputMessage>) -> [Click] {
      sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    }

    private func ups(_ sent: Recorder<InputMessage>) -> [Click] {
      let all = clicks(sent)
      return all.filter { !$0.down }
    }

    private func moves(_ sent: Recorder<InputMessage>) -> [Pointer] {
      sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    }
  }
#endif
