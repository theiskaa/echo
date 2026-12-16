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
        stage.stepSettle(at: late + 10, after: late + 10 - refresh)
        #expect(stage.zooming.isIdle)
      }
    }

    @Test("a zoom to type begun a while after the stage was laid out holds for a moment from when it began")
    func typingHoldsFromItsStart() throws {
      let clock = ManualClock()
      try ControlledStage(room: PictureRoom(whole: whole, row: row), clock: clock)
        .run { stage, pane in
          let laidOut = pane.refreshTime()
          clock.advance(by: .seconds(2))
          let now = pane.refreshTime()
          #expect(now == laidOut + 2)
          pane.input.typing = true
          try #require(!stage.zooming.isIdle)
          stage.stepSettle(at: now + 0.05, after: now)
          #expect(began(stage) == .some(nil))
          stage.stepSettle(at: now + TypingZoom.roomWait, after: now + TypingZoom.roomWait - refresh)
          #expect(began(stage) == now + TypingZoom.roomWait - refresh)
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

    @Test("a zoom to type holds where it starts while Echo's keyboard's room is to come, and no longer than a moment")
    func typingHoldsForTheRoom() throws {
      try controlled.run { stage, pane in
        pane.input.typing = true
        try #require(!stage.zooming.isIdle)
        let now = pane.refreshTime()
        stage.stepSettle(at: now + 0.05, after: now)
        #expect(began(stage) == .some(nil))
        stage.stepSettle(at: now + TypingZoom.roomWait - refresh, after: now)
        #expect(began(stage) == .some(nil))
        // A refresh stalled past the moment the zoom holds for goes on at once.
        stage.stepSettle(at: now + 1, after: now + 1 - refresh)
        #expect(began(stage) == now + 1 - refresh)
      }
    }

    @Test("a zoom to type back to Fit as Echo's keyboard goes holds, then heads for Fit in the room the keyboard left")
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
        #expect(began(stage) == .some(nil))
        pane.room(PictureRoom(whole: whole, row: row))
        stage.update()
        let fit = try #require(pane.stands(at: .fit)?.frame)
        #expect(heading(stage)?.frame == fit)
      }
    }

    // When the settle under way began; nil inside for one no refresh stepped yet, nil for no settle.
    private func began(_ stage: StageView) -> Double?? {
      guard case .settling(_, _, let began, _) = stage.zooming else {
        return nil
      }
      return .some(began)
    }

    // Where the settle under way comes to rest.
    private func heading(_ stage: StageView) -> ZoomLanding? {
      guard case .settling(let landing, _, _, _) = stage.zooming else {
        return nil
      }
      return landing
    }

    // Studio controlled at Fit on a stage an upright phone's size, the keys row up, its waits on a clock of its own.
    private var controlled: ControlledStage {
      ControlledStage(room: PictureRoom(whole: whole, row: row), clock: ManualClock())
    }
  }
#endif
