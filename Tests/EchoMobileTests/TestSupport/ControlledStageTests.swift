#if os(iOS)
  import CoreGraphics
  import EchoTestClock
  import EchoUI
  import EchoViewer
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct ControlledStageTests {
    private let room = PictureRoom(whole: CGSize(width: 402, height: 700), row: 100)

    @Test("a controlled stage shows its window only while its run does, and lets the window, stage and pane go after")
    func letsItAllGo() throws {
      weak var window: UIWindow?
      weak var stage: StageView?
      weak var pane: StagePane?
      var scene: UIWindowScene?
      try autoreleasepool {
        try ControlledStage(room: room, clock: ManualClock())
          .run { shown, controlled in
            window = shown.window
            stage = shown
            pane = controlled
            scene = shown.window?.windowScene
            #expect(shown.window?.isHidden == false)
          }
      }
      #expect(window == nil)
      #expect(stage == nil)
      #expect(pane == nil)
      let windows = try #require(scene?.windows)
      #expect(windows.allSatisfy { $0.isHidden })
    }

    @Test("a wait begun in one run goes with its pane, and the next run's clock has nothing asleep on it")
    func waitsGo() throws {
      let first = ManualClock()
      weak var waiting: StagePane?
      try autoreleasepool {
        try ControlledStage(room: room, clock: first)
          .run { _, pane in
            pane.panMoved()
            waiting = pane
          }
      }
      #expect(waiting == nil)
      let next = ManualClock()
      try ControlledStage(room: room, clock: next)
        .run { _, _ in
          #expect(next.sleeping == 0)
        }
    }

    @Test("a still stood and a picture drawn in one run are in none of the next run's stills or pictures")
    func picturesGo() throws {
      try ControlledStage(room: room, clock: ManualClock())
        .run { _, pane in
          let image = try #require(CGImage.pixel())
          pane.stills.stand(image, region: nil, over: pane.metalLayer)
          pane.drawn.drew(image, PictureTag(generation: 1, frame: 1, qp: 22))
          #expect(pane.stills.cover.whole != nil)
        }
      try ControlledStage(room: room, clock: ManualClock())
        .run { _, pane in
          #expect(pane.stills.cover.whole == nil)
          #expect(pane.drawn.last().count == 0)
        }
    }
  }
#endif
