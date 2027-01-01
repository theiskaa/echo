#if os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewTurnTests {
    // An iPad's full window, upright and sideways.
    private let upright = CGSize(width: 820, height: 1180)
    private let sideways = CGSize(width: 1180, height: 820)
    // A Mac screen taller than wide, leaving no room for the trackpad under its picture in the upright window.
    private let tall = DisplayInfo.screen(1, width: 900, height: 1440)

    @Test(
      "a sideways iPad turned upright mid-drag, a tall Mac leaving no room for the pad, goes to Touch, lets up once"
    )
    func turnMidDragLetsUpOnce() throws {
      try ControlledStage.recording(PictureRoom(whole: sideways), display: tall) { stage, pane, sent in
        try #require(pane.input.touchMode == .trackpad)
        ControlledStage.drag(pane.input, at: CGPoint(x: 100, y: 100), in: CGSize(width: 1000, height: 625))
        try #require(pane.input.padHolds)
        pane.room(PictureRoom(whole: upright))
        stage.frame = CGRect(origin: .zero, size: upright)
        stage.update()
        stage.layoutIfNeeded()
        let ups = sent.all.filter { if case .click(let click) = $0 { !click.down } else { false } }
        #expect(pane.input.touchMode == .touch)
        #expect(!pane.input.padHolds)
        #expect(pane.input.padDeadline == nil)
        #expect(ups.count == 2)
      }
    }

    @Test(
      "turned and back in full screen the same part shows, and the Mac's pointer stays where it is",
      arguments: [1, 1.5]
    )
    func turnsBack(times: CGFloat) throws {
      for pointing in [TouchMode.touch, .trackpad] {
        try fullScreen { stage, pane, sent in
          pane.events.preferred = { pointing }
          pane.settlePointing()
          let fit = try #require(pane.fit)
          pane.zoomed(to: .zoomed(fit * times), middle: StagePane.centre)
          stage.update()
          stage.layoutIfNeeded()
          stage.scroller.contentOffset.x += 100
          let before = try #require(stage.layout.flatMap { stage.shownPart($0) })
          // Near the top of what shows, which doesn't show zoomed sideways about the same middle.
          let corner = CGPoint(x: before.minX + 0.05, y: before.minY + 0.05)
          pane.input.pointerGlided(to: corner, in: CGSize(width: 1, height: 1))
          let moves = ControlledStage.moves(sent).count
          turn(stage, pane, to: PictureRoom(whole: Self.phoneSideways, fills: true))
          if pointing == .trackpad {
            let pointer = stage.convert(pane.input.pointerPoint(in: stage.canvas.bounds.size), from: stage.canvas)
            #expect(stage.bounds.contains(pointer))
          }
          turn(stage, pane, to: PictureRoom(whole: Self.phone, fills: true))
          let after = try #require(stage.layout.flatMap { stage.shownPart($0) })
          #expect(abs(after.midX - before.midX) * stage.canvas.bounds.width < 1)
          #expect(abs(after.midY - before.midY) * stage.canvas.bounds.height < 1)
          #expect(ControlledStage.moves(sent).count == moves)
        }
      }
    }

    @Test("turned and back with a keyboard up the same part shows, and the Mac's pointer stays where it is")
    func turnsBackTyping() throws {
      let upright = PictureRoom(whole: Self.phone, keyboard: 330)
      let sideways = PictureRoom(whole: Self.phoneSideways, keyboard: 210)
      try ControlledStage.recording(upright, display: .retina15) { stage, pane, sent in
        pane.events.preferred = { .trackpad }
        pane.settlePointing()
        pane.zoomed(to: .zoomed(try #require(pane.fit) * 4), middle: StagePane.centre)
        stage.update()
        stage.layoutIfNeeded()
        let before = try #require(stage.layout.flatMap { stage.shownPart($0) })
        // Near the foot of what shows, which the keyboard covers sideways.
        pane.input.pointerGlided(to: CGPoint(x: 0.5, y: before.maxY - 0.02), in: CGSize(width: 1, height: 1))
        let moves = ControlledStage.moves(sent).count
        for room in [sideways, upright] {
          turn(stage, pane, to: room)
          let pointer = stage.convert(pane.input.pointerPoint(in: stage.canvas.bounds.size), from: stage.canvas)
          let shown = stage.uncovered.insetBy(dx: -0.5, dy: -0.5)
          #expect(shown.contains(pointer))
        }
        let after = try #require(stage.layout.flatMap { stage.shownPart($0) })
        #expect(abs(after.midX - before.midX) * stage.canvas.bounds.width < 1)
        #expect(abs(after.midY - before.midY) * stage.canvas.bounds.height < 1)
        #expect(ControlledStage.moves(sent).count == moves)
      }
    }

    @Test(
      "turned in full screen the picture fills the glass before the window has measured its room so",
      arguments: [1, 1.2]
    )
    func fillsAsItTurns(times: CGFloat) throws {
      for (from, to) in [(Self.phone, Self.phoneSideways), (Self.phoneSideways, Self.phone)] {
        try fullScreen(from) { stage, pane, _ in
          let fit = try #require(pane.fit)
          pane.zoomed(to: .zoomed(fit * times), middle: StagePane.centre)
          stage.frame = CGRect(origin: .zero, size: to)
          stage.layoutIfNeeded()
          let size = stage.canvas.bounds.size
          #expect(size.width > to.width - 0.5 && size.height > to.height - 0.5)
          guard times == 1 else {
            return
          }
          pane.room(PictureRoom(whole: to, fills: true))
          stage.update()
          stage.layoutIfNeeded()
          #expect(stage.canvas.bounds.size == size)
        }
      }
    }

    private static let phone = CGSize(width: 402, height: 874)
    private static let phoneSideways = CGSize(width: 874, height: 402)

    private func fullScreen(
      _ glass: CGSize = phone,
      _ body: (StageView, StagePane, Recorder<InputMessage>) throws -> Void
    ) throws {
      try ControlledStage.recording(PictureRoom(whole: glass, fills: true), display: .retina15, body)
    }

    // As the device turns: the window and the stage take their size first, and the window measures its room after.
    private func turn(_ stage: StageView, _ pane: StagePane, to room: PictureRoom) {
      stage.window?.frame.size = room.whole
      stage.frame = CGRect(origin: .zero, size: room.whole)
      stage.layoutIfNeeded()
      pane.room(room)
      stage.update()
      stage.layoutIfNeeded()
    }
  }
#endif
