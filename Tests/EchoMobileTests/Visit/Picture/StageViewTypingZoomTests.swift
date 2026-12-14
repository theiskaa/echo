#if os(iOS)
  import CoreGraphics
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import QuartzCore
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewTypingZoomTests {
    // An upright phone's picture room, whose keys row leaves 600 points of it clear, and Echo's keyboard 300.
    private let whole = CGSize(width: 402, height: 700)
    private let row: CGFloat = 100
    private let keyboard: CGFloat = 300
    // The sample's caret, as shares of Studio's display, 1,440 by 900 points: from 495 to 513 points down.
    private let caret = CGRect(x: 0.3, y: 0.55, width: 0.001, height: 0.02)

    @Test("the keyboard's room coming during the zoom to type lands the caret in the middle of the room it leaves")
    func keyboardRoomDuringTheZoom() throws {
      try typing { stage, pane in
        stage.stepSettle(at: CACurrentMediaTime() + 0.05)
        keyboardCame(pane, stage)
        let landing = try #require(heading(stage))
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        #expect(stage.zooming.isIdle)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(landing.offset.y - middle) < 1)
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
        #expect(stage.uncovered.contains(shown(caret, on: stage)))
      }
    }

    @Test("the zoom to type comes to rest where its spring was going, and the caret heard again moves nothing after")
    func noJumpAfterRest() throws {
      try typing { stage, pane in
        stage.stepSettle(at: CACurrentMediaTime() + 0.05)
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 0.2)
        let landing = try #require(heading(stage))
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        let rested = stage.scroller.contentOffset
        let pixel = 1 / stage.nativeScale
        #expect(abs(rested.x - landing.offset.x) <= pixel)
        #expect(abs(rested.y - landing.offset.y) <= pixel)
        pane.caretHeard(region(caret))
        #expect(stage.following == nil)
        #expect(stage.scroller.contentOffset == rested)
      }
    }

    @Test("the zoom to type asks the Mac only for the room Echo's keyboard leaves, never the taller one before it")
    func noAskForTheTallerRoom() throws {
      let told = Recorder<Viewport>()
      try typing(told: told) { stage, pane in
        stage.stepSettle(at: CACurrentMediaTime() + 0.05)
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 10)
      }
      #expect(!told.all.isEmpty)
      let heights = told.all.compactMap { $0.region.map { Pointer.share($0.height) } }
      #expect(heights.count == told.all.count)
      // The 300 points clear are a third of the display at 100%, with a margin above and below.
      #expect(heights.allSatisfy { $0 < 0.5 })
    }

    @Test("with no room told for Echo's keyboard, the zoom to type asks the Mac a moment into its settle")
    func asksWithoutAKeyboardRoom() throws {
      let told = Recorder<Viewport>()
      try typing(told: told) { stage, _ in
        stage.stepSettle(at: CACurrentMediaTime() + 0.05)
        stage.stepSettle(at: CACurrentMediaTime() + 0.3)
      }
      #expect(told.all.count == 1)
    }

    @Test("a caret the Mac corrects during the zoom to type shows in the clear room as it comes to rest")
    func correctedCaretDuringTheZoom() throws {
      let stale = CGRect(x: 0.3, y: 0.2, width: 0.001, height: 0.02)
      let corrected = CGRect(x: 0.3, y: 0.8, width: 0.001, height: 0.02)
      try typing(at: stale) { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 0.1)
        pane.caretHeard(region(corrected))
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        #expect(stage.zooming.isIdle)
        #expect(stage.uncovered.contains(shown(corrected, on: stage)))
      }
    }

    @Test("the strip of typed text coming late during the zoom to type keeps the caret in the middle of what is left")
    func stripDuringTheZoom() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 0.15)
        pane.room(PictureRoom(whole: whole, row: row, keyboard: keyboard, strip: 60))
        stage.update()
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(stage.uncovered.height - 240) < 0.5)
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
      }
    }

    @Test("over the trackpad, the keyboard's room coming during the zoom to type lands the caret in the room's middle")
    func keyboardRoomOverThePad() throws {
      // An upright iPad's picture room, with the trackpad under the picture, and Echo's keyboard on it.
      let tall = CGSize(width: 804, height: 1074)
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: .trackpad, shape: nil, device: .iPad, clock: ManualClock())
        pane.room(PictureRoom(whole: tall, row: row, deck: true))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: tall)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        pane.caret = caret
        pane.input.typing = true
        stage.stepSettle(at: CACurrentMediaTime() + 0.05)
        let before = try #require(pane.stands(at: pane.zoom))
        pane.room(PictureRoom(whole: tall, row: row, keyboard: keyboard, deck: true))
        stage.update()
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        let stands = try #require(pane.stands(at: pane.zoom))
        #expect(stage.zooming.isIdle)
        #expect(stands.frame.height < before.frame.height)
        #expect(stage.scroller.frame == stands.frame)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
        #expect(stage.uncovered.contains(shown(caret, on: stage)))
      }
    }

    @Test("a pan by hand during the zoom to type stays as the keyboard's room comes and as the keyboard is put away")
    func handPanStays() throws {
      try typing { stage, pane in
        stage.stepSettle(at: CACurrentMediaTime() + 0.1)
        stage.catchZoom()
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        #expect(stage.moveView(CGVector(dx: 1, dy: 0)))
        let panned = stage.scroller.contentOffset
        keyboardCame(pane, stage)
        stage.layoutIfNeeded()
        #expect(stage.following == nil)
        #expect(stage.scroller.contentOffset == panned)
        let zoom = pane.zoom
        pane.keyboardWent(byPerson: true)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == zoom)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        stage.layoutIfNeeded()
        #expect(stage.scroller.contentOffset == panned)
      }
    }

    @Test("put away during its settle, the zoom to type goes back to Fit and rests there")
    func hiddenDuringTheZoom() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 0.1)
        pane.keyboardWent(byPerson: true)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        #expect(stage.layout?.fits == true)
      }
    }

    @Test("a finger landing as the view moves to the caret stops it there and asks the Mac for what shows there")
    func followCutAsks() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        pane.caretHeard(region(CGRect(x: 0.9, y: 0.9, width: 0.001, height: 0.02)))
        #expect(stage.following != nil)
        stage.scroller.contentOffset.x += 40
        stage.followCut()
        #expect(stage.following == nil)
        let layout = try #require(stage.layout)
        let part = try #require(pane.ask.part)
        let shown = try #require(stage.shownPart(layout))
        let slack = part.insetBy(dx: -0.000_1, dy: -0.000_1)
        #expect(slack.contains(shown))
      }
    }

    @Test("with Zoom to Type off, Echo's keyboard coming up leaves the picture at Fit")
    func offStaysAtFit() throws {
      try controlled { stage, pane in
        pane.zoomsToType = false
        pane.caret = caret
        pane.input.typing = true
        #expect(pane.keyboardUp)
        #expect(stage.zooming.isIdle)
        keyboardCame(pane, stage)
        stage.layoutIfNeeded()
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        pane.keyboardWent(byPerson: true)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
      }
    }

    @Test("with Zoom to Type off, a picture zoomed by hand keeps its zoom as the keyboard comes and follows no caret")
    func offFollowsNoCaret() throws {
      try controlled { stage, pane in
        pane.zoomsToType = false
        let fit = try #require(pane.fit)
        pane.take(StageZoom(1, fit: fit), middle: StagePane.centre)
        stage.update()
        stage.layoutIfNeeded()
        let zoom = pane.zoom
        pane.input.typing = true
        keyboardCame(pane, stage)
        stage.layoutIfNeeded()
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == zoom)
        pane.caretHeard(region(CGRect(x: 0.9, y: 0.9, width: 0.001, height: 0.02)))
        #expect(pane.followedCaret == nil)
        #expect(stage.following == nil)
        pane.zoomsToType = true
        #expect(pane.followedCaret != nil)
      }
    }

    @Test("Zoom to Type turned off while the zoom to type holds goes back to Fit, the keyboard still up")
    func turnedOffWhileTyping() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        #expect(pane.zoom != .fit)
        pane.zoomsToType = false
        stage.stepSettle(at: CACurrentMediaTime() + 20)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        #expect(pane.keyboardUp)
        pane.caretHeard(region(CGRect(x: 0.9, y: 0.9, width: 0.001, height: 0.02)))
        #expect(stage.following == nil)
        pane.keyboardWent(byPerson: true)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
      }
    }

    @Test("the zoom to type going back to Fit as Echo's keyboard goes rests the picture in the room the keyboard left")
    func backToFitInTheRoomLeft() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        stage.stepSettle(at: CACurrentMediaTime() + 10)
        try #require(pane.zoom != .fit)
        pane.keyboardWent(byPerson: true)
        try #require(!stage.zooming.isIdle)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        stage.stepSettle(at: CACurrentMediaTime() + 20)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        let fit = try #require(pane.stands(at: .fit)?.frame)
        #expect(stage.pictureFrame == fit)
        #expect(stage.scroller.frame == fit)
      }
    }

    // Runs `body` with Studio controlled at Fit on a stage an upright phone's size, the keys row up, `at` told as the
    // caret, and Echo's keyboard just asked for, so the zoom to type has begun to settle; `told` records what the Mac
    // is told from then on.
    private func typing(
      at caret: CGRect? = nil,
      told: Recorder<Viewport> = Recorder(),
      _ body: (StageView, StagePane) throws -> Void
    ) throws {
      try controlled { stage, pane in
        pane.events.resized = { told.record($0) }
        pane.caret = caret ?? self.caret
        pane.input.typing = true
        #expect(pane.keyboardUp)
        guard case .settling = stage.zooming else {
          Issue.record("the zoom to type didn't settle")
          return
        }
        try body(stage, pane)
      }
    }

    // Runs `body` with Studio controlled at Fit on a stage an upright phone's size, the keys row up.
    private func controlled(_ body: (StageView, StagePane) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: .touch, shape: nil, device: .iPhone, clock: ManualClock())
        pane.room(PictureRoom(whole: whole, row: row))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: whole)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        try body(stage, pane)
      }
    }

    // Echo's keyboard reports the room it takes, and the stage reads the pane again, as the window would.
    private func keyboardCame(_ pane: StagePane, _ stage: StageView) {
      pane.room(PictureRoom(whole: whole, row: row, keyboard: keyboard))
      stage.update()
    }

    // Where the settle under way comes to rest.
    private func heading(_ stage: StageView) -> ZoomLanding? {
      guard case .settling(let landing, _, _, _) = stage.zooming else {
        return nil
      }
      return landing
    }

    // A caret, as shares of the display, where it shows on the stage.
    private func shown(_ caret: CGRect, on stage: StageView) -> CGRect {
      let size = stage.canvas.bounds.size
      let inPicture = CGRect(
        x: caret.minX * size.width,
        y: caret.minY * size.height,
        width: caret.width * size.width,
        height: caret.height * size.height
      )
      return stage.convert(inPicture, from: stage.canvas)
    }

    // A caret, as shares of the display, as the Mac tells it.
    private func region(_ caret: CGRect) -> Region? {
      Region(
        x: Pointer.position(caret.minX),
        y: Pointer.position(caret.minY),
        width: Pointer.position(caret.width),
        height: Pointer.position(caret.height)
      )
    }
  }
#endif
