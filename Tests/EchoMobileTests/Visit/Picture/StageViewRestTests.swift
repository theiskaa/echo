#if os(iOS)
  import CoreGraphics
  import EchoUI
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
        let part = try #require(pane.ask.part)
        #expect(abs(part.maxX - 1) < 0.01)
        #expect(abs(part.maxY - 1) < 0.01)
        let drawn = try #require(stage.map.layer.sublayers?.first?.frame)
        #expect(abs(drawn.maxX - stage.map.bounds.width) < 1)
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

    // Runs `body` with Studio controlled on a stage an upright phone's size, in a window of the test's own, at 100%
    // about the display's middle.
    private func zoomed(pointing: TouchMode, _ body: (StageView, StagePane) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: pointing, shape: nil, device: .iPhone)
        pane.room(PictureRoom(whole: room))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.5, y: 0.5))
        stage.update()
        stage.layoutIfNeeded()
        try body(stage, pane)
      }
    }
  }
#endif
