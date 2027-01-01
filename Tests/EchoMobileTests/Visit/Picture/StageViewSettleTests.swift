#if os(iOS)
  import EchoFront
  import CoreGraphics
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewSettleTests {
    // An upright phone's picture room, whose keys row leaves 600 points of it clear.
    private let whole = CGSize(width: 402, height: 700)
    private let row: CGFloat = 100
    // One refresh at 60 a second.
    private let refresh = 1.0 / 60

    @Test("a zoom asked for begins at the first refresh that steps it, however long after it was asked")
    func beginsAtTheFirstRefresh() throws {
      try controlled.run { stage, pane in
        #expect(stage.zoom(to: .zoomed(2)) == .zooms)
        #expect(began(stage) == .some(nil))
        // The first refresh stalls five seconds after the zoom was asked.
        let late = pane.refreshTime() + 5
        stage.stepSettle(at: late, after: late - refresh)
        #expect(began(stage) == late - refresh)
        #expect(!stage.zooming.isIdle)
        stage.stepSettle(at: late + 10, after: late)
        #expect(stage.zooming.isIdle)
      }
    }

    @Test("a zoom to type begun a while after the stage was laid out begins at the first refresh after it was asked")
    func typingBeginsFromItsStart() throws {
      let clock = ManualClock()
      try ControlledStage(room: PictureRoom(whole: whole, row: row), clock: clock)
        .run { stage, pane in
          let laidOut = pane.refreshTime()
          clock.advance(by: .seconds(2))
          let now = pane.refreshTime()
          #expect(now == laidOut + 2)
          pane.input.typing = true
          try #require(!stage.zooming.isIdle)
          stage.stepSettle(at: now + refresh, after: now)
          #expect(began(stage) == now)
        }
    }

    @Test("a settle caught by a finger before any refresh steps it is over, and a refresh after steps nothing")
    func caughtBeforeItsRefresh() throws {
      try controlled.run { stage, pane in
        #expect(stage.zoom(to: .zoomed(2)) == .zooms)
        stage.catchZoom()
        #expect(stage.zooming.isIdle)
        let zoom = pane.zoom
        let late = pane.refreshTime() + 5
        stage.stepSettle(at: late, after: late - refresh)
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == zoom)
      }
    }

    @Test(
      "a window whose zoom is another once the device turned is stood at there at once, not first at the zoom before",
      arguments: [(PictureZoom.zoomed(2), PictureZoom.zoomed(1.5)), (.zoomed(2), .fit), (.fit, .zoomed(1.5))]
    )
    func turnedOnTheWayToAWindow(before: PictureZoom, after: PictureZoom) throws {
      try controlled.run { stage, pane in
        let centre = StagePane.centre
        pane.zoomed(to: .zoomed(3), middle: centre)
        stage.update()
        stage.layoutIfNeeded()
        #expect(stage.zoom(to: before, middle: before == .fit ? nil : centre, by: .window) == .zooms)
        // The window draws again as the zoom begins, which goes on.
        stage.update()
        try #require(!stage.zooming.isIdle)
        pane.zoomed(to: after, middle: after == .fit ? nil : centre)
        stage.update()
        stage.layoutIfNeeded()
        #expect(stage.zooming.isIdle)
        #expect(pane.zoom == after)
        let shown = try #require(stage.onGlass(CGRect(x: 0, y: 0, width: 1, height: 1)))
        let points = try #require(pane.points)
        #expect(abs(shown.width - points.width * after.value(fit: try #require(pane.fit))) < 1)
      }
    }

    @Test("a trackpad following a pinch follows its zoom as it settles, and lets it go as it rests")
    func padFollowsTheSettle() throws {
      try controlled.run { stage, pane in
        pane.livePinch.zoom = 1
        #expect(stage.zoom(to: .zoomed(2)) == .zooms)
        #expect(pane.livePinch.zoom == 1)
        let now = pane.refreshTime()
        stage.stepSettle(at: now + 0.1, after: now)
        let fit = try #require(pane.fit)
        let target = try #require(pane.zoomed)
        let zoom = try #require(pane.livePinch.zoom)
        #expect(zoom > 1)
        #expect(zoom < target / fit)
        stage.stepSettle(at: now + 10, after: now)
        #expect(stage.zooming.isIdle)
        #expect(pane.livePinch.zoom == nil)
      }
    }

    @Test("the corner of what shows of the picture is told at each step of a zoom, and no longer once it rests")
    func cornerFollowsTheSettle() throws {
      try controlled.run { stage, pane in
        #expect(stage.zoom(to: .zoomed(2)) == .zooms)
        let began = try #require(pane.livePinch.corner)
        let now = pane.refreshTime()
        stage.stepSettle(at: now + 0.1, after: now)
        let corner = try #require(pane.livePinch.corner)
        #expect(corner.y > began.y)
        #expect(corner == CGPoint(x: stage.card.frame.maxX, y: stage.card.frame.maxY))
        stage.stepSettle(at: now + 10, after: now)
        #expect(pane.livePinch.corner == nil)
      }
    }

    @Test("a zoom that rests inside the window's own move is laid out at once, where it showed")
    func restsAtOnceInTheWindowsMove() throws {
      try controlled.run { stage, pane in
        #expect(stage.zoom(to: .zoomed(2)) == .zooms)
        let now = pane.refreshTime()
        UIView.animate(withDuration: 1) {
          stage.stepSettle(at: now + 10, after: now)
        }
        #expect(stage.zooming.isIdle)
        #expect(stage.canvas.layer.animationKeys() == nil)
        #expect(stage.scroller.layer.animationKeys() == nil)
      }
    }

    @Test("a zoom to type moves at its first refresh while Echo's keyboard's room is still to come")
    func typingMovesBeforeTheRoom() throws {
      try controlled.run { stage, pane in
        pane.input.typing = true
        try #require(!stage.zooming.isIdle)
        try #require(pane.keyboardRoomComing)
        let now = pane.refreshTime()
        stage.stepSettle(at: now + refresh, after: now)
        #expect(began(stage) == now)
      }
    }

    @Test("a zoom to type back to Fit as Echo's keyboard goes moves at once, then heads for Fit in the room left")
    func backToFitHeadsForTheRoomLeft() throws {
      try controlled.run { stage, pane in
        pane.input.typing = true
        pane.room(PictureRoom(whole: whole, row: row, keyboard: 300))
        stage.update()
        let now = pane.refreshTime()
        stage.stepSettle(at: now + 10, after: now)
        try #require(stage.zooming.isIdle)
        try #require(pane.zoom != .fit)
        pane.keyboardWent(byPerson: true)
        let went = pane.refreshTime()
        stage.stepSettle(at: went + 0.05, after: went)
        #expect(began(stage) == went)
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        let fit = try #require(pane.stands(at: .fit)?.frame)
        #expect(heading(stage)?.frame == fit)
      }
    }

    // When the settle under way began; nil inside for one no refresh stepped yet, nil for no settle.
    private func began(_ stage: StageView) -> Double?? {
      stage.zooming.settle.map(\.began)
    }

    // Where the settle under way comes to rest.
    private func heading(_ stage: StageView) -> ZoomLanding? {
      stage.zooming.settle?.landing
    }

    // Studio controlled at Fit on a stage an upright phone's size, the keys row up, its waits on a clock of its own.
    private var controlled: ControlledStage {
      ControlledStage(room: PictureRoom(whole: whole, row: row), clock: ManualClock())
    }
  }
#endif
