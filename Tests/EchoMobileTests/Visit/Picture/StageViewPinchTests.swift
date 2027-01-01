#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  /// How the stage's zoom follows fingers that pinch, gives back a pinch that was none, and lets a finger catch it.
  @MainActor
  struct StageViewPinchTests {
    // An upright phone's picture room, whose keys row leaves 600 points of it clear.
    private let room = PictureRoom(whole: CGSize(width: 402, height: 700), row: 100)
    // One refresh at 60 a second.
    private let refresh = 1.0 / 60

    private var controlled: ControlledStage {
      ControlledStage(room: room, clock: ManualClock())
    }

    // A pinch about the middle of the stage, spread this far since its fingers landed there.
    private func pinch(_ spread: CGFloat, on stage: StageView) -> (HeldPinch, CGPoint) {
      let pinch = HeldPinch(target: nil, action: nil)
      pinch.middle = CGPoint(x: stage.bounds.midX, y: stage.bounds.midY)
      pinch.spread = spread
      return (pinch, pinch.middle)
    }

    @Test("a point in the room beside a picture shorter than it is not on the picture, though the scroll view is")
    func onlyThePictureIsOnIt() throws {
      try controlled.run { stage, _ in
        stage.scroller.frame = stage.bounds
        stage.standShown(CGRect(x: 0, y: 300, width: 402, height: 200))
        let beside = CGPoint(x: 200, y: 100)
        try #require(stage.scroller.frame.contains(beside))
        #expect(!stage.onPicture(beside))
        #expect(stage.onPicture(CGPoint(x: 200, y: 400)))
      }
    }

    @Test("a pinch let go before it caught up lands from all the fingers asked for, not from what showed")
    func earlyLiftKeepsTheSpread() throws {
      try controlled.run { stage, pane in
        let fit = try #require(pane.fit)
        let (held, landed) = pinch(1.3, on: stage)
        held.pace = 0.2
        stage.zoom(held, about: landed, since: (landed, 1.3))
        held.phase = .ended
        held.pace = .zero
        stage.zoom(held, about: landed, since: (landed, 1.3))
        let zoom = try #require(pane.zoomed)
        #expect(abs(zoom / fit - 1.3) < 0.01)
      }
    }

    @Test("a pinch let go at a speed that is no number lands where it showed")
    func noNumberLandsWhereItShowed() throws {
      let clock = ManualClock()
      try ControlledStage(room: room, clock: clock)
        .run { stage, pane in
          let fit = try #require(pane.fit)
          let (held, landed) = pinch(1.3, on: stage)
          stage.zoom(held, about: landed, since: (landed, 1.3))
          clock.advance(by: .milliseconds(300))
          held.phase = .changed
          stage.zoom(held, about: landed, since: (landed, 1.3))
          held.phase = .ended
          // Not NaN, which the same rule takes as none: without the rule, NaN would end the whole test run.
          held.pace = .infinity
          stage.zoom(held, about: landed, since: (landed, 1.3))
          let zoom = try #require(pane.zoomed)
          #expect(abs(zoom / fit - 1.3) < 0.01)
        }
    }

    @Test("a scroll with ⌘ whose one notch came all as it began still zooms by it")
    func scrollZoomTakesItsFirstMove() throws {
      try controlled.run { stage, pane in
        let fit = try #require(pane.fit)
        let middle = CGPoint(x: stage.bounds.midX, y: stage.bounds.midY)
        stage.zoom(.began, scrolled: -PictureZoom.scrollStep, about: middle)
        stage.zoom(.ended, scrolled: .zero, about: middle)
        let zoom = try #require(pane.zoomed)
        #expect(zoom > fit)
      }
    }

    @Test("a pinch let go stops waiting to count as paused")
    func letGoEndsThePause() throws {
      try controlled.run { stage, pane in
        let (held, landed) = pinch(1.3, on: stage)
        stage.zoom(held, about: landed, since: (landed, 1.3))
        #expect(pane.pinchPause != nil)
        held.phase = .ended
        stage.zoom(held, about: landed, since: (landed, 1.3))
        #expect(pane.pinchPause == nil)
      }
    }

    @Test("a pinch given back is no zoom of the person's, so the caret is still followed")
    func giveBackMovesNothingByHand() throws {
      let clock = ManualClock()
      try ControlledStage(room: room, clock: clock)
        .run { stage, pane in
          let (held, landed) = pinch(1.06, on: stage)
          stage.zoom(held, about: landed, since: (landed, 1.06))
          clock.advance(by: .milliseconds(300))
          held.phase = .changed
          stage.zoom(held, about: landed, since: (landed, 1.06))
          stage.giveBackZoom()
          try #require(!stage.zooming.isIdle)
          #expect(!pane.caretFollow.paused)
        }
    }

    @Test("a finger landing as a pinch is given back finishes it where it began rather than keeping it halfway")
    func giveBackFinishesOnACatch() throws {
      let clock = ManualClock()
      try ControlledStage(room: room, clock: clock)
        .run { stage, pane in
          let (held, landed) = pinch(1.5, on: stage)
          held.pace = 2
          stage.zoom(held, about: landed, since: (landed, 1.5))
          clock.advance(by: .milliseconds(300))
          held.phase = .changed
          stage.zoom(held, about: landed, since: (landed, 1.5))
          stage.giveBackZoom()
          let now = pane.refreshTime()
          stage.stepSettle(at: now + refresh, after: now)
          stage.stepSettle(at: now + 0.05, after: now + refresh)
          stage.catchZoom()
          #expect(stage.zooming.isIdle)
          #expect(pane.zoom == .fit)
        }
    }

    @Test("a pinch given back as its room loses its Fit stops, and nothing is left following it")
    func giveBackWithNoFitStops() throws {
      try controlled.run { stage, pane in
        let (held, landed) = pinch(1.2, on: stage)
        stage.zoom(held, about: landed, since: (landed, 1.2))
        try #require(!stage.zooming.isIdle)
        pane.room(PictureRoom(whole: CGSize(width: 0, height: 700), row: 100))
        try #require(pane.fit == nil)
        stage.giveBackZoom()
        #expect(stage.zooming.isIdle)
      }
    }

    @Test("a settle caught by a finger leaves a picture shorter than what shows where it showed")
    func caughtStaysPut() throws {
      try controlled.run { stage, pane in
        let fit = try #require(pane.fit)
        #expect(stage.zoom(to: .zoomed(fit * 1.4), about: CGPoint(x: 200, y: 40)) == .zooms)
        let now = pane.refreshTime()
        stage.stepSettle(at: now + refresh, after: now)
        stage.stepSettle(at: now + 0.08, after: now + refresh)
        let shown = stage.card.ground.frame
        try #require(shown.height < stage.uncovered.height - 20)
        stage.catchZoom()
        #expect(abs(stage.card.ground.frame.minY - shown.minY) < 1)
      }
    }

    @Test("over the trackpad, a picture caught on its way back to Fit stays as the window stands its card again")
    func caughtOverTheTrackpadStaysPut() throws {
      let deck = PictureRoom(whole: CGSize(width: 402, height: 874), deck: true)
      try ControlledStage(room: deck, clock: ManualClock(), pointing: .trackpad)
        .run { stage, pane in
          stage.stand(at: pane.standsNow)
          #expect(stage.zoom(to: .zoomed(2)) == .zooms)
          stage.stepSettle(at: pane.refreshTime() + 10, after: pane.refreshTime())
          try #require(stage.zooming.isIdle)
          #expect(stage.zoom(to: .fit) == .zooms)
          // The window stands the card where Fit puts it as the picture settles there.
          stage.stand(at: pane.standsNow)
          let now = pane.refreshTime()
          stage.stepSettle(at: now + refresh, after: now)
          stage.stepSettle(at: now + 0.05, after: now + refresh)
          try #require(!stage.zooming.isIdle)
          stage.catchZoom()
          try #require(pane.zoom != .fit)
          let caught = stage.scroller.convert(stage.canvas.frame.origin, to: stage)
          stage.stand(at: pane.standsNow)
          let stood = stage.scroller.convert(stage.canvas.frame.origin, to: stage)
          #expect(abs(stood.y - caught.y) < 1)
        }
    }

    @Test("a canvas with no height starts no zoom that would show a picture at no place")
    func noHeightNoZoom() throws {
      try controlled.run { stage, _ in
        stage.canvas.bounds = CGRect(x: 0, y: 0, width: stage.canvas.bounds.width, height: 0)
        let answer = stage.zoom(to: .zoomed(2), about: CGPoint(x: 200, y: 200))
        #expect(answer == .noStage)
        #expect(stage.zooming.isIdle)
        let transform = stage.canvas.layer.sublayerTransform
        #expect([transform.m11, transform.m22, transform.m41, transform.m42].allSatisfy { $0.isFinite })
      }
    }
  }
#endif
