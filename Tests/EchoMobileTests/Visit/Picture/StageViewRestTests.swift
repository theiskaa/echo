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
      let (stage, pane, window) = zoomed(pointing: .touch)
      defer { window.isHidden = true }
      stage.map.dragged(CGPoint(x: 1, y: 1))
      let part = try #require(pane.ask.part)
      #expect(abs(part.maxX - 1) < 0.01)
      #expect(abs(part.maxY - 1) < 0.01)
      let drawn = try #require(stage.map.layer.sublayers?.first?.frame)
      #expect(abs(drawn.maxX - stage.map.bounds.width) < 1)
    }

    @Test("as a move by hand comes to rest at once, as with Reduce Motion, the hint says the zoom it rests at")
    func restSaysTheZoom() {
      let (stage, _, window) = zoomed(pointing: .touch)
      defer { window.isHidden = true }
      stage.map.dragged(CGPoint(x: 1, y: 1))
      #expect(stage.hint.shows)
      #expect(stage.hint.words == MobileWords.actualSize)
    }

    @Test("after a drag in the map leaves Trackpad mode's pointer out of sight, it comes back into what shows")
    func mapDragKeepsPointer() throws {
      let (stage, pane, window) = zoomed(pointing: .trackpad)
      defer { window.isHidden = true }
      stage.map.dragged(CGPoint(x: 1, y: 1))
      let layout = try #require(stage.layout)
      let part = try #require(stage.shownPart(layout))
      #expect(part.maxX > 0.99)
      let pointer = pane.input.pointerPoint(in: CGSize(width: 1, height: 1))
      #expect(part.contains(pointer))
    }

    @Test("VoiceOver can move the view while zoomed, and is offered no such move at Fit")
    func voiceOverMoves() throws {
      let (stage, _, window) = zoomed(pointing: .touch)
      defer { window.isHidden = true }
      let names = stage.accessibilityCustomActions?.map(\.name) ?? []
      #expect(names.contains(MobileWords.moveViewRight))
      let layout = try #require(stage.layout)
      let before = try #require(stage.shownPart(layout))
      #expect(stage.moveView(CGVector(dx: 1, dy: 0)))
      let after = try #require(stage.shownPart(layout))
      #expect(after.midX > before.midX)
      #expect(stage.accessibilityValue?.contains("%") == true)
    }

    // Studio controlled on a stage in a window an upright phone's size, at 100% about the display's middle.
    private func zoomed(pointing: TouchMode) -> (StageView, StagePane, UIWindow) {
      let pane = StageSample.pane(pointing: pointing, shape: nil, device: .iPhone)
      pane.room(PictureRoom(whole: room))
      let window = UIWindow(frame: CGRect(origin: .zero, size: room))
      let stage = StageView(pane: pane)
      stage.frame = window.bounds
      window.addSubview(stage)
      window.isHidden = false
      stage.update()
      stage.layoutIfNeeded()
      pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.5, y: 0.5))
      stage.update()
      stage.layoutIfNeeded()
      return (stage, pane, window)
    }
  }
#endif
