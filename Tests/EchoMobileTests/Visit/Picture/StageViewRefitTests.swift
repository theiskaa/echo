#if os(iOS)
  import CoreGraphics
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import EchoWire
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewRefitTests {
    // An iPad's window sideways, and the picture's card there before and after the keys row goes.
    private let room = CGSize(width: 1180, height: 712)
    private let before = CGRect(x: 64, y: 0, width: 1052, height: 656)
    private let after = CGRect(x: 20, y: 0, width: 1140, height: 712)

    @Test("a new fit inside an animation carries the picture, its shape and its card in that one animation")
    func refitRides() throws {
      try stage { stage, laid in
        UIView.animate(withDuration: Motion.slideDuration) {
          stage.stand(at: after)
        }
        #expect(stage.canvas.layer.animation(forKey: "transform") != nil)
        #expect(stage.canvas.layer.animation(forKey: "position") != nil)
        #expect(stage.card.clip.layer.animation(forKey: "bounds.size") != nil)
        #expect(stage.card.ground.layer.animation(forKey: "bounds.size") != nil)
        #expect(stage.canvas.transform == .identity)
        #expect(stage.canvas.frame.origin == .zero)
        #expect(stage.canvas.bounds.size == stage.layout?.size)
        #expect(stage.canvas.bounds.width > laid.width)
      }
    }

    @Test("a new fit outside an animation is taken at once, with nothing left moving")
    func refitAtOnce() throws {
      try stage { stage, laid in
        stage.stand(at: after)
        #expect(stage.canvas.layer.animationKeys() == nil)
        #expect(stage.card.clip.layer.animationKeys() == nil)
        #expect(stage.canvas.transform == .identity)
        #expect(stage.canvas.frame == CGRect(origin: .zero, size: stage.layout?.size ?? .zero))
        #expect(stage.canvas.bounds.width > laid.width)
      }
    }

    // Runs `body` with Studio watched at Fit on a stage an iPad's sideways room, in a window of the test's own, the
    // picture standing where its card is with the keys row up, and the picture's view's size laid out there.
    private func stage(_ body: (StageView, CGSize) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: .touch, shape: nil, device: .iPad, watching: true, clock: ManualClock())
        pane.room(PictureRoom(whole: room))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.stand(at: before)
        stage.layoutIfNeeded()
        let laid = stage.canvas.bounds.size
        try #require(laid == stage.layout?.size)
        try body(stage, laid)
      }
    }
  }
#endif
