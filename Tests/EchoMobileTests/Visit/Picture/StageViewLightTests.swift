#if os(iOS)
  import CoreGraphics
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
      let (stage, window, fingers) = trackpad()
      defer { window.isHidden = true }
      let pad = try #require(DeckRule.pad(in: room, picture: picture))
      fingers.placed([
        ObjectIdentifier(fingers): CGPoint(x: pad.midX, y: pad.midY),
        ObjectIdentifier(stage): CGPoint(x: picture.midX, y: picture.midY),
      ])
      #expect(lights(on: stage) == 1)
    }

    @Test("as the person gives control back, the pad's lights go at once, though no finger moved")
    func watchingClearsTheLights() throws {
      let (stage, window, fingers) = trackpad()
      defer { window.isHidden = true }
      let pad = try #require(DeckRule.pad(in: room, picture: picture))
      fingers.placed([ObjectIdentifier(fingers): CGPoint(x: pad.midX, y: pad.midY)])
      #expect(lights(on: stage) == 1)
      stage.pane?.input.cover(true)
      #expect(fingers.placing == false)
      #expect(lights(on: stage) == 0)
    }

    // Studio controlled in Trackpad mode on a stage an upright phone's size, the picture at its top and the pad under
    // it, with the watch of every finger the stage has.
    private func trackpad() -> (StageView, UIWindow, FingerWatch) {
      let pane = StageSample.pane(pointing: .trackpad, shape: nil, device: .iPhone)
      pane.room(PictureRoom(whole: room))
      let window = UIWindow(frame: CGRect(origin: .zero, size: room))
      let stage = StageView(pane: pane)
      stage.frame = window.bounds
      window.addSubview(stage)
      window.isHidden = false
      stage.update()
      stage.stand(at: picture)
      return (stage, window, stage.fingerWatch ?? FingerWatch(target: nil, action: nil))
    }

    // How many lights the stage shows, the ones fading out not counted.
    private func lights(on stage: StageView) -> Int {
      let layers = stage.layer.sublayers ?? []
      return layers.filter { $0 is CAGradientLayer && $0.opacity > 0 }
        .count
    }
  }
#endif
