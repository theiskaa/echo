#if os(iOS)
  import EchoFront
  import CoreGraphics
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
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
        refresh(stage, in: 0.05)
        keyboardCame(pane, stage)
        let landing = try #require(heading(stage))
        refresh(stage, in: 10)
        #expect(stage.zooming.isIdle)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(landing.offset.y - middle) < 1)
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
        #expect(stage.uncovered.contains(shown(caret, on: stage)))
      }
    }

    @Test("the zoom to type starts moving at the first refresh after typing begins, before the keyboard tells its room")
    func movesAtOnce() throws {
      let clock = ManualClock()
      try typing(clock: clock) { stage, _ in
        let moved = try #require(firstMove(stage, clock: clock))
        #expect(moved < 1.5 / 120)
      }
    }

    @Test("the keyboard's room coming as the zoom to type moves sends it on at the speed it has, never from rest")
    func roomKeepsTheSpeed() throws {
      let clock = ManualClock()
      try typing(clock: clock) { stage, pane in
        frames(stage, 4, clock: clock)
        let before = stage.zooming.velocity(at: pane.refreshTime()).speed
        keyboardCame(pane, stage)
        let after = stage.zooming.velocity(at: pane.refreshTime()).speed
        #expect(before > 0)
        #expect(abs(after - before) < before * 0.05)
      }
    }

    @Test("the zoom to type moves on the spring Echo's keyboard rises on, and takes the one it first tells as it comes")
    func ridesTheKeyboard() throws {
      try typing(keyboardTime: 0.5) { stage, _ in
        #expect(response(stage) == Motion.typingSettle(keyboard: 0.5))
      }
      try typing { stage, pane in
        #expect(response(stage) == Motion.zoomSettle)
        refresh(stage, in: 1.0 / 120)
        pane.keyboard(moves: 0.4)
        keyboardCame(pane, stage)
        #expect(response(stage) == Motion.typingSettle(keyboard: 0.4))
        #expect(Motion.typingSettle(keyboard: 0.4) < Motion.zoomSettle)
      }
    }

    @Test("the zoom to type back to Fit, moving as the keyboard's room goes, rests in the room left, never from rest")
    func backToFitOnTheWay() throws {
      let clock = ManualClock()
      try typing(clock: clock) { stage, pane in
        keyboardCame(pane, stage)
        refresh(stage, in: 10)
        pane.keyboardWent(byPerson: true)
        frames(stage, 4, clock: clock)
        let before = stage.zooming.velocity(at: pane.refreshTime()).speed
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        let after = stage.zooming.velocity(at: pane.refreshTime()).speed
        #expect(before < 0)
        #expect(abs(after - before) < abs(before) * 0.05)
        let fit = try #require(pane.stands(at: .fit)?.frame)
        #expect(heading(stage)?.frame == fit)
        refresh(stage, in: 20)
        #expect(stage.zooming.isIdle)
        #expect(stage.pictureFrame == fit)
      }
    }

    @Test("the zoom to type comes to rest where its spring was going, and the caret heard again moves nothing after")
    func noJumpAfterRest() throws {
      try typing { stage, pane in
        refresh(stage, in: 0.05)
        keyboardCame(pane, stage)
        refresh(stage, in: 0.2)
        let landing = try #require(heading(stage))
        refresh(stage, in: 10)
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
        refresh(stage, in: 0.05)
        keyboardCame(pane, stage)
        refresh(stage, in: 10)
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
        refresh(stage, in: 0.05)
        refresh(stage, in: 0.3)
      }
      #expect(told.all.count == 1)
    }

    @Test("a caret the Mac corrects during the zoom to type shows in the clear room as it comes to rest")
    func correctedCaretDuringTheZoom() throws {
      let stale = CGRect(x: 0.3, y: 0.2, width: 0.001, height: 0.02)
      let corrected = CGRect(x: 0.3, y: 0.8, width: 0.001, height: 0.02)
      try typing(at: stale) { stage, pane in
        keyboardCame(pane, stage)
        refresh(stage, in: 0.1)
        pane.caretHeard(region(corrected))
        refresh(stage, in: 10)
        #expect(stage.zooming.isIdle)
        #expect(stage.uncovered.contains(shown(corrected, on: stage)))
      }
    }

    @Test("the strip of typed text coming late during the zoom to type keeps the caret in the middle of what is left")
    func stripDuringTheZoom() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        refresh(stage, in: 0.15)
        pane.room(PictureRoom(whole: whole, row: row, keyboard: keyboard, strip: 60))
        stage.update()
        refresh(stage, in: 10)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(stage.uncovered.height - 240) < 0.5)
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
      }
    }

    @Test("over the trackpad, the keyboard's room coming during the zoom to type lands the caret in the room's middle")
    func keyboardRoomOverThePad() throws {
      // An upright iPad's picture room, with the trackpad under the picture, and Echo's keyboard on it.
      let tall = CGSize(width: 804, height: 1074)
      let pad = ControlledStage(
        room: PictureRoom(whole: tall, row: row, deck: true),
        clock: ManualClock(),
        pointing: .trackpad,
        device: .iPad
      )
      try pad.run { stage, pane in
        pane.caret = caret
        pane.input.typing = true
        refresh(stage, in: 0.05)
        let before = try #require(pane.stands(at: pane.zoom))
        pane.room(PictureRoom(whole: tall, row: row, keyboard: keyboard, deck: true))
        stage.update()
        refresh(stage, in: 10)
        let stands = try #require(pane.stands(at: pane.zoom))
        #expect(stage.zooming.isIdle)
        #expect(stands.frame.height < before.frame.height)
        #expect(stage.scroller.frame == stands.frame)
        let middle = caret.midY * stage.canvas.bounds.height - stage.uncovered.height / 2
        #expect(abs(stage.scroller.contentOffset.y - middle) < 1)
        #expect(stage.uncovered.contains(shown(caret, on: stage)))
      }
    }

    @Test(
      "over the trackpad, what shows of the picture goes up with the zoom as Echo's keyboard comes, never over the pad",
      arguments: [0.55, 0.9]
    )
    func padInSightDuringTheZoom(field: CGFloat) throws {
      try overThePad(caretAt: field) { stage, pane, clock in
        let before = try #require(pane.padSplit(at: pane.zoomed ?? .zero)?.pad)
        let foot = stage.card.frame.maxY
        pane.input.typing = true
        pane.room(underPhone(keyboard: keyboard))
        stage.update()
        #expect(abs(stage.card.frame.maxY - foot) < 1)
        let after = try #require(pane.padSplit(at: pane.zoomed ?? .zero)?.pad)
        let pace = try CriticalSpring.pace(response: #require(response(stage)))
        let way = feet(stage, clock: clock)
        // The window moves the pad's top on the same spring.
        let rise = before.minY - after.minY
        let tops = way.indices.map { refreshes in
          after.minY + CriticalSpring.step(rise, speed: .zero, pace: pace, by: CGFloat(refreshes) / 120).offset
        }
        let sights = zip(way, tops)
        #expect(sights.allSatisfy { $0 < $1 })
        let steps = zip(way, way.dropFirst())
        #expect(steps.allSatisfy { abs($0 - $1) < 20 })
        #expect(stage.scroller.frame == pane.stands(at: pane.zoom)?.frame)
      }
    }

    @Test(
      "back from the text, the picture goes on from where it shows, and what shows of it goes down with the zoom",
      arguments: [0.7, 0.9]
    )
    func backFromLowOverThePad(field: CGFloat) throws {
      try overThePad(caretAt: field) { stage, pane, clock in
        pane.input.typing = true
        pane.room(underPhone(keyboard: keyboard))
        stage.update()
        refresh(stage, in: 10)
        #expect(stage.zooming.isIdle)
        pane.keyboardWent(byPerson: true)
        let before = top(stage)
        let foot = stage.card.frame.maxY
        pane.room(underPhone())
        stage.update()
        stage.scroller.layoutIfNeeded()
        #expect(abs(top(stage) - before) < 1)
        #expect(abs(stage.card.frame.maxY - foot) < 1)
        let way = feet(stage, clock: clock)
        let steps = zip(way, way.dropFirst())
        #expect(steps.allSatisfy { abs($0 - $1) < 20 })
        #expect(stage.scroller.frame == pane.stands(at: pane.zoom)?.frame)
      }
    }

    @Test("a pan by hand during the zoom to type stays as the keyboard's room comes and as the keyboard is put away")
    func handPanStays() throws {
      try typing { stage, pane in
        refresh(stage, in: 0.2)
        stage.catchZoom()
        refresh(stage, in: 10)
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
        refresh(stage, in: 0.1)
        pane.keyboardWent(byPerson: true)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        refresh(stage, in: 10)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        #expect(stage.layout?.fits == true)
      }
    }

    @Test("a finger landing as the view moves to the caret stops it there and asks the Mac for what shows there")
    func followCutAsks() throws {
      try typing { stage, pane in
        keyboardCame(pane, stage)
        refresh(stage, in: 10)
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

    @Test("a look elsewhere leaves the zoom to type, never as the person's own, and one pinched to Fit stays there")
    func keptOverALook() throws {
      try typing { stage, pane in
        refresh(stage, in: 10)
        let zoom = pane.zoom
        #expect(zoom != .fit)
        pane.input.activeChanged(false)
        #expect(pane.zoom == zoom)
        #expect(pane.ownScale == .fit)
        pane.input.activeChanged(true)
        let fit = try #require(pane.fit)
        pane.movedByHand(to: fit)
        pane.take(.fit, middle: nil)
        pane.input.activeChanged(false)
        pane.input.activeChanged(true)
        #expect(pane.input.typing)
        #expect(pane.zoom == .fit)
      }
    }

    @Test("with Zoom to Type off, Echo's keyboard coming up leaves the picture at Fit")
    func offStaysAtFit() throws {
      try controlled.run { stage, pane in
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
      try controlled.run { stage, pane in
        pane.zoomsToType = false
        let fit = try #require(pane.fit)
        pane.take(PictureZoom(1, fit: fit), middle: StagePane.centre)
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
        refresh(stage, in: 10)
        #expect(pane.zoom != .fit)
        pane.zoomsToType = false
        refresh(stage, in: 20)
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
        refresh(stage, in: 10)
        try #require(pane.zoom != .fit)
        pane.keyboardWent(byPerson: true)
        try #require(!stage.zooming.isIdle)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        refresh(stage, in: 20)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == .fit)
        let fit = try #require(pane.stands(at: .fit)?.frame)
        #expect(stage.pictureFrame == fit)
        #expect(stage.scroller.frame == fit)
      }
    }

    @Test("the pointer at an edge glides nothing while the zoom to type settles, and does once it rests")
    func noGlideWhileSettling() throws {
      try typing { stage, _ in
        refresh(stage, in: 0.05)
        stage.followFinger(CGPoint(x: stage.uncovered.midX, y: stage.uncovered.maxY - 1))
        #expect(!stage.glider.running)
        refresh(stage, in: 10)
        #expect(stage.zooming.isIdle)
        stage.followFinger(CGPoint(x: stage.uncovered.midX, y: stage.uncovered.maxY - 1))
        #expect(stage.glider.running)
        stage.endGlide()
      }
    }

    // Runs `body` with Studio controlled at Fit on a stage an upright phone's size, the keys row up, `at` told as the
    // caret, Echo's keyboard told to take `keyboardTime` before, and the keyboard just asked for, so the zoom to type
    // has begun to settle; `told` records what the Mac is told from then on.
    private func typing(
      at caret: CGRect? = nil,
      keyboardTime: Double? = nil,
      clock: ManualClock = ManualClock(),
      told: Recorder<Viewport> = Recorder(),
      _ body: (StageView, StagePane) throws -> Void
    ) throws {
      let made = ControlledStage(room: PictureRoom(whole: whole, row: row), clock: clock)
      try made.run { stage, pane in
        pane.events.resized = { told.record($0) }
        pane.keyboardTime = keyboardTime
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

    // Runs `body` with Studio controlled in Trackpad mode on a stage an upright phone's size, zoomed by hand to 1.9
    // times Fit and standing above the pad, as the window stands it, the text's caret `field` of the way down the
    // display.
    private func overThePad(
      caretAt field: CGFloat,
      _ body: (StageView, StagePane, ManualClock) throws -> Void
    ) throws {
      let clock = ManualClock()
      try ControlledStage(room: underPhone(), clock: clock, pointing: .trackpad)
        .run { stage, pane in
          let fit = try #require(pane.fit)
          pane.take(PictureZoom(fit * 1.9, fit: fit), middle: StagePane.centre)
          stage.update()
          stage.stand(at: pane.standsNow)
          stage.layoutIfNeeded()
          pane.caret = CGRect(x: 0.3, y: field, width: 0.001, height: 0.02)
          try body(stage, pane, clock)
        }
    }

    // An upright phone's picture room that leaves the trackpad a place under the picture above Echo's keyboard.
    private func underPhone(keyboard: CGFloat = 0) -> PictureRoom {
      PictureRoom(whole: CGSize(width: 402, height: 800), row: row, keyboard: keyboard, deck: true)
    }

    // Where what shows of the picture ends, down the stage: now, and at each refresh at 120 Hz until the zoom rests,
    // two seconds' of them at most.
    private func feet(_ stage: StageView, clock: ManualClock) -> [CGFloat] {
      var way = [stage.card.frame.maxY]
      while !stage.zooming.isIdle, way.count < 240 {
        frames(stage, 1, clock: clock)
        way.append(stage.card.frame.maxY)
      }
      #expect(stage.zooming.isIdle)
      return way
    }

    // Studio controlled at Fit on a stage an upright phone's size, the keys row up, its waits on a clock of its own.
    private var controlled: ControlledStage {
      ControlledStage(room: PictureRoom(whole: whole, row: row), clock: ManualClock())
    }

    // The refresh `seconds` from now on the stage's refreshes' clock steps the settle under way; one no refresh stepped
    // yet begins now.
    private func refresh(_ stage: StageView, in seconds: Double) {
      guard let now = stage.pane?.refreshTime() else {
        Issue.record("the stage has no pane to read the refreshes' clock")
        return
      }
      stage.stepSettle(at: now + seconds, after: now)
    }

    // Echo's keyboard reports the room it takes, and the stage reads the pane again, as the window would.
    private func keyboardCame(_ pane: StagePane, _ stage: StageView) {
      pane.room(PictureRoom(whole: whole, row: row, keyboard: keyboard))
      stage.update()
    }

    // The stage's refreshes at 120 Hz, `count` of them, `clock` keeping their time.
    private func frames(_ stage: StageView, _ count: Int, clock: ManualClock) {
      for _ in 0..<count {
        guard let last = stage.pane?.refreshTime() else {
          return
        }
        clock.advance(by: .seconds(1.0 / 120))
        stage.stepSettle(at: last + 1.0 / 120, after: last)
      }
    }

    // How long after the settle's start, stepped a refresh at a time at 120 Hz, the picture first shows a zoom other
    // than the one it started at; nil where it hasn't within a second.
    private func firstMove(_ stage: StageView, clock: ManualClock) -> Double? {
      let from = stage.canvas.layer.sublayerTransform.m11
      for frame in 1...120 {
        frames(stage, 1, clock: clock)
        if stage.canvas.layer.sublayerTransform.m11 != from {
          return Double(frame) / 120
        }
      }
      return nil
    }

    // The response of the spring the settle under way moves on; nil for none.
    private func response(_ stage: StageView) -> Double? {
      guard case .settling(_, let motion, _, _) = stage.zooming else {
        return nil
      }
      return Double(motion.response)
    }

    // Where the settle under way comes to rest.
    private func heading(_ stage: StageView) -> ZoomLanding? {
      guard case .settling(let landing, _, _, _) = stage.zooming else {
        return nil
      }
      return landing
    }

    // Where the picture's top shows on the stage, by its scroll and the transform a zoom under way shows it by.
    private func top(_ stage: StageView) -> CGFloat {
      let transform = CATransform3DGetAffineTransform(stage.canvas.layer.sublayerTransform)
      let size = stage.canvas.bounds.size
      let offset = PinchTransform.offset(of: transform, scrolled: stage.scroller.bounds.origin, size: size)
      return stage.scroller.frame.minY - offset.y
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
