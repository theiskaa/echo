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
  struct StageViewRestTests {
    // An upright phone's picture room.
    private let room = CGSize(width: 402, height: 700)

    @Test("a drag in the map at the same zoom asks the Mac for what shows where the view rests, as the map shows")
    func mapDragRests() throws {
      try zoomed(pointing: .touch) { stage, pane in
        stage.map.dragged(CGPoint(x: 1, y: 1))
        stage.map.lifted()
        let part = try #require(pane.ask.part)
        #expect(abs(part.maxX - 1) < 0.01)
        #expect(abs(part.maxY - 1) < 0.01)
        let drawn = try #require(stage.map.layer.sublayers?.first?.frame)
        #expect(abs(drawn.maxX - stage.map.bounds.width) < 1)
      }
    }

    @Test("a drag in the map corner to corner over the whole picture asks the Mac nothing until the finger lifts")
    func mapDragAsksAtLift() throws {
      try zoomed(pointing: .touch) { stage, pane in
        try stood(pane)
        var told: [Viewport] = []
        pane.events.resized = { told.append($0) }
        for step in 1...72 {
          let share = CGFloat(step) / 72
          stage.map.dragged(CGPoint(x: share, y: share))
        }
        #expect(told.isEmpty)
        stage.map.lifted()
        #expect(told.count == 1)
        let part = try #require(pane.ask.part)
        #expect(abs(part.maxX - 1) < 0.01)
        #expect(abs(part.maxY - 1) < 0.01)
      }
    }

    @Test("a glide of the view by the pointer asks the Mac nothing as it goes, and for where it ended as it ends")
    func glideAsksAtItsEnd() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        try stood(pane)
        var told: [Viewport] = []
        pane.events.resized = { told.append($0) }
        stage.glider.start(in: nil)
        let layout = try #require(stage.layout)
        let room = stage.uncovered.size
        let end = layout.offset(CGPoint(x: layout.size.width, y: layout.size.height), room: room)
        let start = stage.scroller.contentOffset
        for step in 1...60 {
          let share = CGFloat(step) / 60
          let offset = CGPoint(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share)
          stage.scroll(to: offset, by: .hand)
          stage.moves(to: offset, heading: CGPoint(x: 1, y: 1))
        }
        #expect(told.isEmpty)
        stage.endGlide()
        #expect(!stage.glider.running)
        #expect(told.count == 1)
        let part = try #require(pane.ask.part)
        #expect(abs(part.maxX - 1) < 0.01)
      }
    }

    @Test("as a move by hand comes to rest at once, as with Reduce Motion, the hint says the zoom it rests at")
    func restSaysTheZoom() throws {
      try zoomed(pointing: .touch) { stage, _ in
        stage.map.dragged(CGPoint(x: 1, y: 1))
        #expect(stage.hint.shows)
        #expect(stage.hint.words == MobileWords.actualSize)
      }
    }

    @Test("after a drag in the map leaves Trackpad mode's pointer out of sight, it comes back into what shows")
    func mapDragKeepsPointer() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        stage.map.dragged(CGPoint(x: 1, y: 1))
        let layout = try #require(stage.layout)
        let part = try #require(stage.shownPart(layout))
        #expect(part.maxX > 0.99)
        let pointer = pane.input.pointerPoint(in: CGSize(width: 1, height: 1))
        #expect(part.contains(pointer))
      }
    }

    @Test("a drag in the map at the same zoom moves the view at once: no settle runs, and the Mac is asked once")
    func mapDragJumps() throws {
      try zoomed(pointing: .touch) { stage, pane in
        var told: [Viewport] = []
        pane.events.resized = { told.append($0) }
        stage.map.dragged(CGPoint(x: 1, y: 1))
        stage.map.lifted()
        #expect(stage.zooming.isIdle)
        #expect(told.count == 1)
        let region = try #require(told.last?.region)
        let part = try #require(pane.ask.part)
        #expect(abs(part.maxX - 1) < 0.01)
        #expect(region.width > 0)
      }
    }

    @Test("taking control in Trackpad mode of a view moved away from the pointer while watching brings it into sight")
    func takingControlKeepsPointer() throws {
      try zoomed(pointing: .trackpad, watching: true) { stage, pane in
        stage.map.dragged(CGPoint(x: 1, y: 1))
        let layout = try #require(stage.layout)
        let watched = try #require(stage.shownPart(layout))
        #expect(!watched.contains(pane.input.pointerPoint(in: CGSize(width: 1, height: 1))))
        var chrome = try #require(pane.chrome)
        chrome.mode = .controlling
        pane.draw(chrome)
        stage.update()
        stage.layoutIfNeeded()
        #expect(pane.input.controlling)
        let resting = try #require(stage.layout)
        let shown = try #require(stage.shownPart(resting))
        #expect(shown.contains(pane.input.pointerPoint(in: CGSize(width: 1, height: 1))))
      }
    }

    @Test("as control begins in Trackpad mode the pointer shows at once, where the first tap will click")
    func takingControlShowsPointer() throws {
      try zoomed(pointing: .trackpad, watching: true) { stage, pane in
        #expect(!stage.marks.showsPointer)
        var chrome = try #require(pane.chrome)
        chrome.mode = .controlling
        pane.draw(chrome)
        stage.update()
        #expect(stage.marks.showsPointer)
      }
    }

    @Test("the keys row coming up after control began over the pointer brings it into what shows above the row")
    func keysRowKeepsPointer() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        let size = stage.canvas.bounds.size
        let layout = try #require(stage.layout)
        let part = try #require(stage.shownPart(layout))
        let low = CGPoint(x: part.midX * size.width, y: (part.maxY - 0.005) * size.height)
        pane.input.pointerGlided(to: low, in: size)
        pane.room(PictureRoom(whole: room, row: 120))
        stage.update()
        stage.layoutIfNeeded()
        let shown = stage.convert(stage.uncovered, to: stage.canvas)
        let pointer = pane.input.pointerPoint(in: size)
        let near = shown.insetBy(dx: -0.5, dy: -0.5)
        #expect(near.contains(pointer))
      }
    }

    @Test("a VoiceOver move of the view in Trackpad mode brings the pointer along, and stops following the caret")
    func voiceOverMoveKeepsPointer() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        let now = stage.scroller.contentOffset
        stage.following = (FollowSpring(from: now, to: now, response: Motion.follow), nil)
        #expect(stage.moveView(CGVector(dx: 1, dy: 0)))
        #expect(stage.following == nil)
        #expect(pane.caretFollow.paused)
        let layout = try #require(stage.layout)
        let part = try #require(stage.shownPart(layout))
        #expect(part.contains(pane.input.pointerPoint(in: CGSize(width: 1, height: 1))))
      }
    }

    @Test("the pointer moving the view, pushed in Trackpad mode or glided, is never fought by the caret until a key")
    func pointerPausesTheCaret() throws {
      let far = Region(x: 100, y: 100, width: 60, height: 1300)
      for pointing in [TouchMode.trackpad, .touch] {
        try zoomed(pointing: pointing) { stage, pane in
          let key = InputMessage.text(try #require(TypedText("a")))
          pane.input.send(key)
          pane.caretHeard(far)
          #expect(stage.following != nil)
          let low = CGPoint(x: stage.uncovered.midX, y: stage.uncovered.maxY - 1)
          if pointing == .trackpad {
            stage.showPointer(at: stage.convert(low, to: stage.canvas))
          } else {
            stage.followFinger(low)
            stage.glide(over: 0.1)
          }
          #expect(stage.following == nil)
          pane.caretHeard(far)
          #expect(stage.following == nil)
          stage.endGlide()
          pane.input.send(key)
          pane.caretHeard(far)
          #expect(stage.following != nil)
          stage.stopFollowing()
        }
      }
    }

    @Test("Back to Last Click moves only the view to the click, never the pointer, and pauses caret following")
    func backToClick() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        let layout = try #require(stage.layout)
        let pointer = pane.input.pointerPoint(in: CGSize(width: 1, height: 1))
        pane.input.lastClick = CGPoint(x: 0.95, y: 0.9)
        stage.backToClick()
        let part = try #require(stage.shownPart(layout))
        #expect(part.maxX > 0.9)
        #expect(part.maxY > 0.85)
        #expect(pane.input.pointerPoint(in: CGSize(width: 1, height: 1)) == pointer)
        #expect(pane.caretFollow.paused)
      }
    }

    @Test("the map comes as the person moves the view, stays a moment after the last move, and never for the caret's")
    func mapWhileMoving() throws {
      let clock = ManualClock()
      try zoomed(pointing: .touch, clock: clock) { stage, _ in
        #expect(!stage.map.shows)
        let there = stage.scroller.contentOffset
        stage.scroll(to: CGPoint(x: there.x + 10, y: there.y), by: .typing)
        #expect(!stage.map.shows)
        stage.scroll(to: CGPoint(x: there.x + 20, y: there.y), by: .hand)
        #expect(stage.map.shows)
        #expect(stage.mapTimer != nil)
        clock.advance(by: ZoomMap.hold / 2)
        stage.mapWaited()
        #expect(stage.map.shows)
        #expect(stage.mapTimer != nil)
        clock.advance(by: ZoomMap.hold / 2)
        stage.mapWaited()
        #expect(!stage.map.shows)
        #expect(stage.mapTimer == nil)
      }
    }

    @Test("the map stays under a finger that holds it still, and a tap still lands on it as it fades")
    func mapHeldAndFading() throws {
      let clock = ManualClock()
      try zoomed(pointing: .touch, clock: clock) { stage, _ in
        let there = stage.scroller.contentOffset
        stage.scroll(to: CGPoint(x: there.x + 20, y: there.y), by: .hand)
        let pan = HeldPan()
        stage.map.drag(pan)
        clock.advance(by: ZoomMap.hold * 2)
        stage.mapWaited()
        #expect(stage.map.shows)
        pan.stands = .ended
        stage.map.drag(pan)
        clock.advance(by: ZoomMap.hold * 2)
        stage.mapWaited()
        #expect(!stage.map.shows)
        let middle = CGPoint(x: stage.map.bounds.midX, y: stage.map.bounds.midY)
        #expect(stage.map.hitTest(middle, with: nil) === stage.map)
      }
    }

    @Test(
      "with Echo's keyboard up the map goes and with no pad Show Map stands in its corner; once asked the map is back"
    )
    func showMapWhileTyping() throws {
      try zoomed(pointing: .touch) { stage, pane in
        pane.keyboardUp = true
        stage.refreshMap()
        #expect(!stage.map.shows)
        let top = stage.scroller.frame.minY + ZoomHintLook.mapInset
        let corner = CGPoint(x: stage.uncovered.maxX - ZoomHintLook.mapInset - 1, y: top + ZoomHintLook.button / 2)
        #expect(stage.mapButtons.reaches(corner))
        stage.mapButtons.showMap()
        #expect(pane.mapAsked)
        #expect(stage.map.shows)
        pane.keyboardWent(byPerson: true)
        #expect(!pane.mapAsked)
      }
    }

    @Test("over a trackpad Show Map stands on the pad under the zoomed picture, clear of the pad's corner")
    func showMapOnThePad() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        pane.keyboardUp = true
        stage.refreshMap()
        let pad = try #require(pane.padSplit(at: 1)?.pad)
        let frame = stage.mapButtons.frame
        #expect(pad.contains(frame))
        #expect(!frame.intersects(stage.padPlaces(pad).corner))
        #expect(stage.mapButtons.reaches(CGPoint(x: frame.midX, y: frame.midY)))
      }
    }

    @Test("a zoomed picture casts no shadow on the trackpad as it grows with Echo's keyboard going")
    func noShadowOnThePad() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        pane.room(PictureRoom(whole: room, row: 48, keyboard: 250, deck: true))
        stage.update()
        let stands = try #require(pane.stands(at: pane.zoom)).frame
        stage.stand(at: stands)
        #expect(stage.card.ground.layer.shadowOpacity == 0)
        // The window moves the card first, and tells the pane its room after.
        stage.stand(at: CGRect(x: stands.minX, y: stands.minY, width: stands.width, height: stands.height + 100))
        #expect(stage.card.ground.layer.shadowOpacity == 0)
      }
    }

    @Test("a picture that is itself the trackpad keeps its shadow as Echo's keyboard raises it past the stage's top")
    func raisedPadKeepsItsShadow() throws {
      let sideways = PictureRoom(whole: CGSize(width: 760, height: 390), keyboard: 250, rail: .leading)
      try ControlledStage(room: sideways, clock: ManualClock(), pointing: .trackpad)
        .run { stage, pane in
          // The person works low on the picture, which rises to show the place above the keyboard.
          pane.place(CGPoint(x: 0.5, y: 0.9), in: CGSize(width: 1, height: 1))
          let raised = try #require(pane.standsNow)
          #expect(raised.minY < 0)
          stage.stand(at: raised)
          #expect(stage.card.ground.layer.shadowOpacity == 1)
        }
    }

    @Test("Show Map stays on the pad as the strip of typed text shortens the pad and the picture lays out the same")
    func showMapFollowsThePad() throws {
      try zoomed(pointing: .trackpad) { stage, pane in
        pane.room(PictureRoom(whole: room, row: 48, keyboard: 250, deck: true))
        pane.keyboardUp = true
        stage.update()
        stage.layoutIfNeeded()
        let before = try #require(pane.padSplit(at: 1)?.pad)
        #expect(before.contains(stage.mapButtons.frame))
        pane.room(PictureRoom(whole: room, row: 48, keyboard: 250, strip: 40, deck: true))
        stage.update()
        let after = try #require(pane.padSplit(at: 1)?.pad)
        #expect(after.maxY < before.maxY)
        #expect(after.contains(stage.mapButtons.frame))
        #expect(!stage.mapButtons.frame.intersects(stage.padPlaces(after).corner))
      }
    }

    @Test(
      "as the map comes back for Show Map, Back to Last Click stays in its place, never where the finger was",
      arguments: [TouchMode.trackpad, .touch]
    )
    func backStaysPut(pointing: TouchMode) throws {
      try zoomed(pointing: pointing) { stage, pane in
        pane.input.lastClick = CGPoint(x: 0.5, y: 0.5)
        pane.keyboardUp = true
        stage.refreshMap()
        let buttons = stage.mapButtons
        let inset = ZoomHintLook.button / 2
        let first = CGPoint(x: inset, y: inset)
        let last = CGPoint(x: buttons.bounds.maxX - inset, y: inset)
        let back = try #require(buttons.hitTest(first, with: nil))
        #expect(buttons.hitTest(last, with: nil) !== back)
        let stood = back.convert(back.bounds, to: stage)
        buttons.showMap()
        #expect(back.convert(back.bounds, to: stage) == stood)
        #expect(buttons.hitTest(last, with: nil) !== back)
      }
    }

    @Test("VoiceOver names the zoom at the display's own size Actual size, as the zoom hint does")
    func actualSizeName() throws {
      try zoomed(pointing: .touch) { stage, _ in
        let names = stage.accessibilityCustomActions?.map(\.name) ?? []
        #expect(names.contains(MobileWords.actualSize))
      }
    }

    @Test("VoiceOver has Show Map and Back to Last Click among the picture's actions only while their buttons show")
    func mapButtonsAreActions() throws {
      try zoomed(pointing: .touch) { stage, pane in
        let buttons = [MobileWords.showMap, MobileWords.backToClick]
        var offered: [UIAccessibilityCustomAction] {
          stage.accessibilityCustomActions?.filter { buttons.contains($0.name) } ?? []
        }
        pane.input.lastClick = CGPoint(x: 0.95, y: 0.9)
        #expect(offered.isEmpty)
        pane.keyboardUp = true
        #expect(offered.map(\.name) == buttons)
        for action in offered {
          #expect(action.actionHandler?(action) == true)
        }
        #expect(pane.mapAsked)
        #expect(offered.map(\.name) == [MobileWords.backToClick])
        #expect(!stage.backToClick())
      }
    }

    @Test("with Reduce Motion, Fit from a zoom comes to rest at once, without a settle")
    func reduceMotionFit() throws {
      try zoomed(pointing: .touch) { stage, pane in
        stage.marks.reduceMotion = true
        #expect(pane.ask(.fit) == .zooms)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoomed == nil)
        #expect(stage.layout?.fits == true)
      }
    }

    @Test("VoiceOver can move the view while zoomed, and says where it stands")
    func voiceOverMoves() throws {
      try zoomed(pointing: .touch) { stage, _ in
        let names = stage.accessibilityCustomActions?.map(\.name) ?? []
        #expect(names.contains(MobileWords.moveViewRight))
        let layout = try #require(stage.layout)
        let before = try #require(stage.shownPart(layout))
        #expect(stage.moveView(CGVector(dx: 1, dy: 0)))
        let after = try #require(stage.shownPart(layout))
        #expect(after.midX > before.midX)
        #expect(stage.accessibilityValue?.contains("%") == true)
      }
    }

    // The pictures of the part shown started, over the last picture of the whole display, as after Fit.
    private func stood(_ pane: StagePane) throws {
      let image = try #require(CGImage.pixel())
      pane.stills.stand(image, region: nil, over: pane.metalLayer)
      pane.region = pane.ask.region
      pane.pictures = pane.ask.pixels
    }

    @Test("with Reduce Motion, the map brought back while typing shows the part the view followed the caret to")
    func mapFollowsTheCaretAtOnce() throws {
      try zoomed(pointing: .touch) { stage, pane in
        stage.marks.reduceMotion = true
        pane.keyboardUp = true
        stage.mapButtons.showMap()
        let part = try #require(stage.map.layer.sublayers?.first)
        let before = part.frame
        pane.input.send(InputMessage.text(try #require(TypedText("a"))))
        pane.caretHeard(Region(x: 100, y: 100, width: 60, height: 1300))
        #expect(stage.following == nil)
        #expect(part.frame != before)
      }
    }

    @Test("with Reduce Motion, a swipe in from the edge has the zoomed view there at once, and asks the Mac for it")
    func edgeWithoutMotion() throws {
      try zoomed(pointing: .touch) { stage, pane in
        stage.marks.reduceMotion = true
        let layout = try #require(stage.layout)
        stage.reveal(CGPoint(x: stage.canvas.bounds.width, y: stage.canvas.bounds.midY))
        let shown = try #require(stage.shownPart(layout))
        #expect(abs(shown.maxX - 1) < 0.01)
        let part = try #require(pane.ask.part)
        #expect(part.contains(shown))
      }
    }

    // Runs `body` with Studio controlled, or watched, on a stage an upright phone's size, in a window of the test's
    // own, at 100% about the display's middle.
    private func zoomed(
      pointing: TouchMode,
      watching: Bool = false,
      clock: ManualClock = ManualClock(),
      _ body: (StageView, StagePane) throws -> Void
    ) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(
          pointing: pointing,
          shape: nil,
          device: .iPhone,
          watching: watching,
          clock: clock
        )
        pane.room(PictureRoom(whole: room))
        try window.withStage(pane, size: room) { stage in
          stage.update()
          stage.layoutIfNeeded()
          pane.wholeFirst.drew(nil)
          pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.5, y: 0.5))
          stage.update()
          stage.layoutIfNeeded()
          try body(stage, pane)
        }
      }
    }
  }
#endif
