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

  /// What fingers on the picture send in Trackpad mode, on a real stage in a window: one placing the pointer in a roomy
  /// room, moving it by its travel and clicking at it in a smaller one, and two scrolling under them.
  @MainActor
  struct StageViewPictureTests {
    private let studio = DisplayInfo.retina15
    // A Mac screen taller than wide, leaving no room for the trackpad under its picture in an upright iPad's window.
    private let tall = DisplayInfo.screen(1, width: 900, height: 1440)

    @Test("on a stage 599 points wide a tap on the picture clicks at the pointer, never where the finger is")
    func narrowTapClicksAtThePointer() throws {
      try onStage(CGSize(width: 599, height: 1000)) { stage, pane, sent in
        let point = try quarter(of: stage)
        try #require(stage.stroke(landedAt: point) == .pointer(Click.primary))
        let pointer = pane.input.pointerPoint(in: stage.canvas.bounds.size)
        tap(pane.input, stage: stage, at: point)
        let all = ControlledStage.clicks(sent)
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
        ControlledStage.slide(pane.input, stage: stage, from: point, by: 30)
        let moved = try #require(ControlledStage.moves(sent).last)
        let across = Pointer.share(moved.x) * stage.canvas.bounds.width
        #expect(across > before.x)
        #expect(abs(across - point.x) > 40)
        #expect(ControlledStage.clicks(sent).isEmpty)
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
        let moved = try #require(ControlledStage.moves(sent).last)
        #expect(moved.x == Pointer.position(onCanvas.x / stage.canvas.bounds.width))
        #expect(ControlledStage.clicks(sent).isEmpty)
      }
    }

    @Test(
      "two fingers on the picture scroll the Mac where they landed, and the drawn pointer shows",
      arguments: [CGSize(width: 874, height: 402), CGSize(width: 402, height: 874), CGSize(width: 1180, height: 820)]
    )
    func pictureScrollsUnderFingers(room: CGSize) throws {
      try onStage(room) { stage, _, sent in
        let point = try quarter(of: stage)
        stage.marks.showPointer(at: nil)
        Scrolling()
          .fingers(landedAt: point, on: stage)
        let size = stage.canvas.bounds.size
        let onCanvas = stage.convert(point, to: stage.canvas)
        let moves = ControlledStage.moves(sent)
        #expect(moves.count == 1)
        #expect(moves.first?.x == Pointer.position(onCanvas.x / size.width))
        #expect(moves.first?.y == Pointer.position(onCanvas.y / size.height))
        #expect(sent.all.contains { if case .scroll = $0 { true } else { false } })
        #expect(stage.marks.showsPointer)
      }
    }

    @Test("fingers that pinch a little before they scroll still scroll the Mac where they landed")
    func pinchedFirst() throws {
      try onStage(CGSize(width: 874, height: 402)) { stage, _, sent in
        let point = try quarter(of: stage)
        let across = stage.convert(point, to: stage.canvas).x / stage.canvas.bounds.width
        // Without it a pinch is caught up with over time, and the picture hasn't moved yet at its start.
        stage.marks.reduceMotion = true
        let pinch = HeldPinch(target: nil, action: nil)
        pinch.middle = point
        pinch.spread = 1.05
        Scrolling()
          .fingers(landedAt: point, on: stage) {
            stage.zoom(pinch, about: point, since: (point, 1.05))
            #expect(stage.convert(point, to: stage.canvas).x / stage.canvas.bounds.width != across)
          }
        #expect(ControlledStage.moves(sent).first?.x == Pointer.position(across))
      }
    }

    @Test(
      "two fingers' tap that slipped into a scroll, or a third finger landing beside them, puts the pointer back",
      arguments: [false, true]
    )
    func scrollUnmeant(joined: Bool) throws {
      try onStage(CGSize(width: 874, height: 402)) { stage, pane, sent in
        let unit = CGSize(width: 1, height: 1)
        let aimed = pane.input.pointerPoint(in: unit)
        Scrolling()
          .fingers(landedAt: try quarter(of: stage), on: stage, up: 12, resting: .milliseconds(60), joined: joined)
        #expect(ControlledStage.moves(sent).count == 2)
        let back = pane.input.pointerPoint(in: unit)
        #expect(abs(back.x - aimed.x) < 0.001 && abs(back.y - aimed.y) < 0.001)
        #expect(!pane.input.pointer.isCoasting)
      }
    }

    @Test("after a scroll near an edge of a zoomed picture the pointer's next move doesn't make the view jump")
    func noJumpAfterScroll() throws {
      try onStage(CGSize(width: 874, height: 402)) { stage, pane, _ in
        pane.zoomed(to: .zoomed(3), middle: CGPoint(x: 0.5, y: 0.5))
        stage.update()
        stage.layoutIfNeeded()
        let shown = stage.uncovered
        let point = CGPoint(x: shown.maxX - 10, y: shown.midY)
        let edge = stage.convert(point, to: stage.canvas)
        Scrolling()
          .fingers(landedAt: point, on: stage)
        let offset = stage.scroller.contentOffset
        stage.gestures.landed(Landing(at: point, on: stage))
        stage.showPointer(at: CGPoint(x: edge.x - 2, y: edge.y))
        #expect(stage.scroller.contentOffset == offset)
        stage.showPointer(at: CGPoint(x: edge.x + 2, y: edge.y))
        #expect(abs(stage.scroller.contentOffset.x - offset.x - 2) < 1)
      }
    }

    @Test("two fingers on the pad scroll the Mac at the pointer, though a zoomed picture runs on under the pad")
    func padScrollsAtThePointer() throws {
      try onStage(CGSize(width: 402, height: 874)) { stage, pane, sent in
        pane.zoomed(to: .zoomed(3), middle: CGPoint(x: 0.5, y: 0.2))
        stage.update()
        stage.layoutIfNeeded()
        let pad = try #require(stage.pad)
        let point = CGPoint(x: pad.midX / 2, y: pad.midY)
        try #require(!stage.onPicture(point))
        try #require(stage.canvas.bounds.contains(stage.convert(point, to: stage.canvas)))
        let pointer = pane.input.pointerPoint(in: CGSize(width: 1, height: 1))
        Scrolling()
          .fingers(landedAt: point, on: stage)
        let across = ControlledStage.moves(sent)
          .map(\.x)
        #expect(across == [Pointer.position(pointer.x)])
        #expect(sent.all.contains { if case .scroll = $0 { true } else { false } })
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
        let lift = FingerSample(point: at, time: .milliseconds(60))
        _ = input.padLifted(lift, cancelled: false, in: ControlledStage.travel(turned))
        #expect(ControlledStage.clicks(sent).isEmpty)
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
      let room = PictureRoom(whole: whole, keyboard: keyboard, deck: true)
      try ControlledStage.recording(room, display: display ?? studio) { stage, pane, sent in
        stage.stand(at: pane.stands(at: .fit)?.frame)
        try #require(pane.input.touchMode == .trackpad)
        try body(stage, pane, sent)
      }
    }

    // A finger landing on the stage.
    private final class Landing: UITouch {
      private let place: CGPoint
      private weak var stage: UIView?

      init(at place: CGPoint, on stage: UIView) {
        self.place = place
        self.stage = stage
        super.init()
      }

      override func location(in view: UIView?) -> CGPoint {
        stage?.convert(place, to: view) ?? place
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
      let lift = FingerSample(point: point, time: .milliseconds(60))
      _ = input.padLifted(lift, cancelled: false, in: ControlledStage.travel(picture))
    }
  }
#endif
