#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  /// What a finger's slide over the picture does while the person only watches, on a real stage in a window.
  @MainActor
  struct StageViewWatchingTests {
    private let room = CGSize(width: 402, height: 700)
    // A finger that rolled this far slid, and UIKit still reads it as a tap.
    private let rolled = StageGesture.tapSlack + 2

    @Test("a slide at Fit bounces Control once, though UIKit reads it as a tap too, and the next tap bounces it again")
    func slideBounces() throws {
      try watching { stage, _, told in
        try slide(on: stage, from: middle(of: stage), by: CGPoint(x: 0, y: -rolled))
        #expect(told.all == ["bounce"])
        try stage.tapped(as: .scroll, at: middle(of: stage))
        #expect(told.all == ["bounce"])
        try slide(on: stage, from: middle(of: stage), by: .zero)
        try stage.tapped(as: .scroll, at: middle(of: stage))
        #expect(told.all == ["bounce", "bounce"])
      }
    }

    @Test("a tap that rolled on a covered picture still puts away what covers it, and its slide bounces nothing")
    func rolledTapUncovers() throws {
      try watching { stage, pane, told in
        pane.input.cover(true)
        try slide(on: stage, from: middle(of: stage), by: CGPoint(x: 0, y: -rolled))
        #expect(told.all.isEmpty)
        try stage.tapped(as: .scroll, at: middle(of: stage))
        #expect(told.all == ["uncover"])
      }
    }

    @Test("a finger in from the edge or taken by iOS, one beside the picture, and one that pans it bounce nothing")
    func otherSlides() throws {
      try watching { stage, pane, told in
        let frame = stage.card.frame
        let up = CGPoint(x: 0, y: -60)
        try slide(on: stage, from: middle(of: stage), by: up, cancelled: true)
        #expect(told.all.isEmpty)
        let edge = CGPoint(x: 1, y: frame.midY)
        try #require(stage.onPicture(edge))
        slide(on: stage, from: edge, by: CGPoint(x: 60, y: 0))
        #expect(told.all.isEmpty)
        let beside = CGPoint(x: frame.midX, y: frame.maxY + 40)
        try #require(!stage.onPicture(beside))
        slide(on: stage, from: beside, by: up)
        #expect(told.all.isEmpty)
        pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.5, y: 0.5))
        stage.update()
        stage.layoutIfNeeded()
        try #require(stage.scroller.isScrollEnabled)
        try slide(on: stage, from: middle(of: stage), by: up)
        #expect(told.all.isEmpty)
      }
    }

    @Test("a finger still down as control stopped bounces nothing as it lifts")
    func controlStoppedUnderIt() throws {
      try watching { stage, _, told in
        stage.gestures.holdOff()
        try slide(on: stage, from: middle(of: stage), by: CGPoint(x: 0, y: -60))
        #expect(told.all.isEmpty)
      }
    }

    @Test("a double tap held and dragged zooms the picture, and bounces nothing")
    func oneFingerZoomed() throws {
      try watching { stage, _, told in
        let start = try middle(of: stage)
        let up = CGPoint(x: 0, y: -60)
        stage.oneFingerZoom(.began, at: start)
        stage.oneFingerZoom(.changed, at: CGPoint(x: start.x, y: start.y + up.y))
        try #require(!stage.zooming.isIdle)
        slide(on: stage, from: start, by: up)
        #expect(told.all.isEmpty)
      }
    }

    private func middle(of stage: StageView) throws -> CGPoint {
      let middle = CGPoint(x: stage.card.frame.midX, y: stage.card.frame.midY)
      try #require(stage.onPicture(middle))
      return middle
    }

    // One finger that lands at `point` of the stage, slides by `way`, and lifts or is taken.
    private func slide(on stage: StageView, from point: CGPoint, by way: CGPoint, cancelled: Bool = false) {
      let end = FingerSample(point: CGPoint(x: point.x + way.x, y: point.y + way.y), time: .milliseconds(200))
      stage.fingerWatch?.landed(.zero)
      stage.fingerWatch?.travelled(way, .milliseconds(150))
      stage.fingerWatch?.ended(ObjectIdentifier(stage), end, cancelled)
      stage.fingerWatch?.lifted(end.time)
    }

    // Studio watched at Fit, and each time Control was asked to bounce or what covers the picture to go.
    private func watching(_ body: (StageView, StagePane, Recorder<String>) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(
          pointing: .touch,
          shape: nil,
          device: .iPhone,
          watching: true,
          clock: ManualClock()
        )
        let told = Recorder<String>()
        pane.events.watchingInput = { told.record("bounce") }
        pane.events.uncover = { told.record("uncover") }
        pane.room(PictureRoom(whole: room))
        try window.withStage(pane, size: room) { stage in
          stage.update()
          stage.layoutIfNeeded()
          try body(stage, pane, told)
        }
      }
    }
  }
#endif
