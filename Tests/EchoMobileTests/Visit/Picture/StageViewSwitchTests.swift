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
  struct StageViewSwitchTests {
    // An upright phone's picture room.
    private let room = CGSize(width: 402, height: 700)
    // The sample's display, and another of its size.
    private let studio = DisplayInfo(
      id: 1,
      name: "",
      pixelWidth: 2880,
      pixelHeight: 1800,
      pointWidth: 1440,
      pointHeight: 900
    )
    private let twin = DisplayInfo(
      id: 2,
      name: "",
      pixelWidth: 2880,
      pixelHeight: 1800,
      pointWidth: 1440,
      pointHeight: 900
    )

    @Test("a switch to a display of the same size at the same zoom opens at the middle kept for the display")
    func switchOpensAtKeptMiddle() throws {
      try stage { stage, pane in
        let kept = CGPoint(x: 0.75, y: 0.55)
        pane.keptZoom = { $0 == 2 ? KeptZoom(zoom: 1, middle: kept) : nil }
        pane.show(display: twin)
        stage.update()
        stage.layoutIfNeeded()
        let shown = try #require(stage.layout.flatMap { stage.shownPart($0) })
        #expect(abs(shown.midX - kept.x) < 0.02)
        #expect(abs(shown.midY - kept.y) < 0.02)
      }
    }

    @Test("a switch stops a zoom settling on the display before, and opens at the one switched to's kept zoom")
    func switchStopsTheSettle() throws {
      try stage { stage, pane in
        pane.keptZoom = { $0 == 2 ? KeptZoom(zoom: 1, middle: CGPoint(x: 0.75, y: 0.7)) : nil }
        _ = stage.zoom(to: .fit)
        #expect(!stage.zooming.isIdle)
        pane.show(display: twin)
        #expect(stage.zooming.isIdle)
        stage.update()
        stage.layoutIfNeeded()
        #expect(pane.zoom == .zoomed(1))
        #expect(stage.layout?.fits == false)
      }
    }

    @Test("a switch forgets the caret kept in sight, so the first on the display switched to is a new place")
    func switchForgetsTheCaret() throws {
      try stage { stage, pane in
        stage.follow(caret: CGRect(x: 0.3, y: 0.55, width: 0.001, height: 0.02))
        #expect(stage.keptCaret != nil)
        pane.show(display: twin)
        #expect(stage.keptCaret == nil)
      }
    }

    // A stage in a window over the sample's pane, at 100% about the middle of its display.
    private func stage(_ body: (StageView, StagePane) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: .touch, shape: nil, device: .iPhone, clock: ManualClock())
        pane.room(PictureRoom(whole: room))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        pane.show(display: studio)
        stage.update()
        stage.layoutIfNeeded()
        pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.25, y: 0.3))
        stage.update()
        stage.layoutIfNeeded()
        try body(stage, pane)
      }
    }
  }
#endif
