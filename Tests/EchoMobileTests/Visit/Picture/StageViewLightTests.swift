#if os(iOS)
  import CoreGraphics
  import EchoTestClock
  import EchoTestSupport
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageViewLightTests {
    // An upright phone's picture room, and Studio's picture at its top.
    private let room = CGSize(width: 402, height: 700)
    private let picture = CGRect(x: 8, y: 8, width: 386, height: 241)

    @Test("a finger lights the pad only where the pad shows, never over the picture")
    func lightsOnlyOverThePad() throws {
      try trackpad { stage, fingers in
        let pad = try #require(DeckRule.frame(in: room, picture: picture))
        fingers.placed([
          ObjectIdentifier(fingers): CGPoint(x: pad.midX, y: pad.midY),
          ObjectIdentifier(stage): CGPoint(x: picture.midX, y: picture.midY),
        ])
        #expect(lights(on: stage) == 1)
      }
    }

    @Test("a finger resting on the pad while another moves keeps one place of its trail, not one each time it is told")
    func restingFingerKeepsOnePlace() throws {
      try trackpad { stage, fingers in
        let pad = try #require(DeckRule.frame(in: room, picture: picture))
        let resting = ObjectIdentifier(fingers)
        let moving = ObjectIdentifier(stage)
        let still = CGPoint(x: pad.midX, y: pad.midY)
        for step in 0..<50 {
          fingers.placed([resting: still, moving: CGPoint(x: pad.minX + CGFloat(step), y: pad.midY)])
        }
        #expect(stage.marks.pad.trails[resting]?.points.count == 1)
      }
    }

    @Test("as the person gives control back, the pad's lights go at once, though no finger moved")
    func watchingClearsTheLights() throws {
      try trackpad { stage, fingers in
        let pad = try #require(DeckRule.frame(in: room, picture: picture))
        fingers.placed([ObjectIdentifier(fingers): CGPoint(x: pad.midX, y: pad.midY)])
        #expect(lights(on: stage) == 1)
        stage.pane?.input.cover(true)
        #expect(fingers.placing == false)
        #expect(lights(on: stage) == 0)
      }
    }

    @Test("zoomed so no pad shows, the fingers' places are no longer worked out as they move, and come back at Fit")
    func zoomedPlacesNothing() throws {
      try trackpad { stage, fingers in
        #expect(fingers.placing)
        stage.stand(at: nil)
        #expect(!fingers.placing)
        stage.stand(at: picture)
        #expect(fingers.placing)
      }
    }

    // Runs `body` with Studio controlled in Trackpad mode on a stage an upright phone's size, in a window of the
    // test's own, the picture at its top and the pad under it, and the watch of every finger the stage has.
    private func trackpad(_ body: (StageView, FingerWatch) throws -> Void) throws {
      try UIWindow.test { window in
        let pane = StageSample.pane(pointing: .trackpad, shape: nil, device: .iPhone, clock: ManualClock())
        pane.room(PictureRoom(whole: room))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.stand(at: picture)
        let fingers = try #require(stage.fingerWatch)
        try body(stage, fingers)
      }
    }

    // How many presses the stage shows under fingers, wherever on it they are drawn, the ones fading out not counted.
    private func lights(on stage: StageView) -> Int {
      presses(in: stage.layer)
    }

    // The presses showing in `layer` and the layers in it.
    private func presses(in layer: CALayer) -> Int {
      let own = layer.name == PadMarks.pressName && layer.opacity > 0 ? 1 : 0
      let sublayers = layer.sublayers ?? []
      let inside = sublayers.map(presses(in:))
      return own + inside.reduce(0, +)
    }
  }
#endif
