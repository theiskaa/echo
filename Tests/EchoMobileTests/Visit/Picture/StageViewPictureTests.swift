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

  /// What a finger on the picture sends in Trackpad mode, on a real stage in a window: placing the pointer in a roomy
  /// room, moving it by its travel and clicking at it in a smaller one.
  @MainActor
  struct StageViewPictureTests {
    private let studio = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 2880,
      pixelHeight: 1800,
      pointWidth: 1440,
      pointHeight: 900
    )
    // A Mac screen taller than wide, leaving no room for the trackpad under its picture in an upright iPad's window.
    private let tall = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 1800,
      pixelHeight: 2880,
      pointWidth: 900,
      pointHeight: 1440
    )

    @Test("on a stage 599 points wide a tap on the picture clicks at the pointer, never where the finger is")
    func narrowTapClicksAtThePointer() throws {
      try onStage(CGSize(width: 599, height: 1000)) { stage, pane, sent in
        let point = try quarter(of: stage)
        try #require(stage.stroke(landedAt: point) == .pointer(Click.primary))
        let pointer = pane.input.pointerPoint(in: stage.canvas.bounds.size)
        tap(pane.input, stage: stage, at: point)
        let all = clicks(sent)
        let downs = all.filter(\.down)
        #expect(downs.count == 1)
        #expect(downs.first?.x == Pointer.position(pointer.x / stage.canvas.bounds.width))
        #expect(downs.first?.x != Pointer.position(0.25))
      }
    }

    @Test("on a stage 599 points wide a slide on the picture moves the pointer by its travel from where it was")
    func narrowSlideMovesByTravel() throws {
      try onStage(CGSize(width: 599, height: 1000)) { stage, pane, sent in
        let point = try quarter(of: stage)
        let before = pane.input.pointerPoint(in: stage.canvas.bounds.size)
        slide(pane.input, stage: stage, from: point, by: 30)
        let moved = try #require(moves(sent).last)
        let across = Pointer.share(moved.x) * stage.canvas.bounds.width
        #expect(across > before.x)
        #expect(abs(across - point.x) > 40)
        #expect(clicks(sent).isEmpty)
      }
    }

    @Test("on a stage 600 points wide a touch on the picture puts the pointer under it and clicks nothing")
    func roomyTouchPlaces() throws {
      try onStage(CGSize(width: 600, height: 1000)) { stage, pane, sent in
        let point = try quarter(of: stage)
        try #require(stage.stroke(landedAt: point) == .place)
        tap(pane.input, stage: stage, at: point)
        let onCanvas = stage.convert(point, to: stage.canvas)
        stage.place(at: onCanvas)
        let moved = try #require(moves(sent).last)
        #expect(moved.x == Pointer.position(onCanvas.x / stage.canvas.bounds.width))
        #expect(clicks(sent).isEmpty)
      }
    }

    @Test("with a keyboard up, an iPad places over the pad left and moves the pointer with none, as a phone does")
    func keyboardUp() throws {
      let iPad = CGSize(width: 820, height: 1180)
      try onStage(iPad, keyboard: 320) { stage, _, _ in
        try #require(stage.pad != nil)
        let point = try quarter(of: stage)
        #expect(stage.stroke(landedAt: point) == .place)
      }
      try onStage(iPad, keyboard: 640) { stage, _, _ in
        try #require(stage.pad == nil)
        let point = try quarter(of: stage)
        #expect(stage.stroke(landedAt: point) == .pointer(Click.primary))
      }
      try onStage(CGSize(width: 402, height: 874), keyboard: 320) { stage, _, _ in
        let point = try quarter(of: stage)
        #expect(stage.stroke(landedAt: point) == .pointer(Click.primary))
      }
    }

    @Test("a stage resized across 600 points changes what the next finger on the picture does, not the one down")
    func resizedAcrossTheLine() throws {
      try onStage(CGSize(width: 600, height: 1000)) { stage, pane, _ in
        let point = try quarter(of: stage)
        var landing = LandedStroke()
        landing.landed(stage.stroke(landedAt: point))
        resize(stage, pane, to: CGSize(width: 599, height: 1000))
        let narrow = try quarter(of: stage)
        landing.landed(stage.stroke(landedAt: narrow))
        #expect(landing.stroke == .place)
        landing.lifted()
        landing.landed(stage.stroke(landedAt: narrow))
        #expect(landing.stroke == .pointer(Click.primary))
      }
    }

    @Test("a sideways iPad turned upright into Touch with a tap still deciding forgets it: its lift clicks nothing")
    func turnWithAPendingTap() throws {
      try onStage(CGSize(width: 1180, height: 820), display: tall) { stage, pane, sent in
        let input = pane.input
        let pad = try #require(stage.pad)
        let at = CGPoint(x: pad.midX, y: pad.midY)
        input.fingerLanded(at: .zero)
        let picture = stage.canvas.bounds.size
        input.padLanded(FingerSample(point: at, time: .zero), stroke: .pointer(Click.primary), in: picture)
        try #require(input.padDeadline != nil)
        resize(stage, pane, to: CGSize(width: 820, height: 1180))
        #expect(input.touchMode == .touch)
        #expect(input.padDeadline == nil)
        let turned = stage.canvas.bounds.size
        _ = input.padLifted(FingerSample(point: at, time: .milliseconds(60)), cancelled: false, in: travel(turned))
        #expect(clicks(sent).isEmpty)
      }
    }

    // A controlled stage in a window of this size, in Trackpad mode as the room says, the Mac's picture, the studio's
    // unless another display is given, shown at Fit where its card stands, with the room drawing the trackpad's deck
    // under it where it has room for one.
    private func onStage(
      _ whole: CGSize,
      keyboard: CGFloat = 0,
      display: DisplayInfo? = nil,
      _ body: (StageView, StagePane, Recorder<InputMessage>) throws -> Void
    ) throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        pane.room(PictureRoom(whole: whole, keyboard: keyboard, deck: true))
        pane.show(display: display ?? studio)
        pane.draw(.studio(.controlling))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: whole)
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

    private func resize(_ stage: StageView, _ pane: StagePane, to whole: CGSize) {
      pane.room(PictureRoom(whole: whole, deck: true))
      stage.frame = CGRect(origin: .zero, size: whole)
      stage.update()
      stage.layoutIfNeeded()
      stage.stand(at: pane.stands(at: .fit)?.frame)
    }

    // A point a quarter of the way into the picture each way, on the stage.
    private func quarter(of stage: StageView) throws -> CGPoint {
      let picture = stage.scroller.frame
      try #require(picture.width > 0 && picture.height > 0)
      return CGPoint(x: picture.minX + picture.width / 4, y: picture.minY + picture.height / 4)
    }

    // One finger on the picture, still, lifted soon: a tap.
    private func tap(_ input: StageInput, stage: StageView, at point: CGPoint) {
      let stroke = stage.stroke(landedAt: point)
      let picture = stage.canvas.bounds.size
      input.fingerLanded(at: .zero, stroke: stroke)
      input.padLanded(FingerSample(point: point, time: .zero), stroke: stroke, in: picture)
      _ = input.padLifted(FingerSample(point: point, time: .milliseconds(60)), cancelled: false, in: travel(picture))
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

    private func moves(_ sent: Recorder<InputMessage>) -> [Pointer] {
      sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
    }
  }
#endif
