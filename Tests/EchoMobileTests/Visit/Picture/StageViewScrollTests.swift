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
  struct StageViewScrollTests {
    private let room = CGSize(width: 1000, height: 700)
    private let studio = DisplayInfo(
      id: 2,
      name: "",
      pixelWidth: 1920,
      pixelHeight: 1200,
      pointWidth: 1920,
      pointHeight: 1200
    )

    @Test("a trackpad's scroll through the stage keeps UIKit's speed to its lift, so the lift coasts")
    func liftKeepsSpeed() throws {
      try controlled { stage, _ in
        let pan = Scrolling()
        pan.step(.began, to: CGPoint(x: 0, y: -22), speed: CGPoint(x: 0, y: -800), on: stage)
        pan.step(.changed, to: CGPoint(x: 0, y: -111), speed: CGPoint(x: 0, y: -2_800), on: stage)
        pan.step(.ended, to: CGPoint(x: 0, y: -111), speed: CGPoint(x: 0, y: -2_800), on: stage)
        #expect(stage.pane?.input.isCoasting == true)
        stage.coaster.stop()
      }
    }

    @Test("every change of a trackpad's scroll through the stage goes to the Mac as the movement since the last")
    func everyChangeGoes() throws {
      try controlled { stage, sent in
        let pan = Scrolling()
        pan.step(.began, to: CGPoint(x: 0, y: -22), on: stage)
        pan.step(.changed, to: CGPoint(x: 0, y: -111), on: stage)
        pan.step(.changed, to: CGPoint(x: 0, y: -158), on: stage)
        pan.step(.ended, to: CGPoint(x: 0, y: -158), on: stage)
        let moved = sent.all.compactMap { message -> Int32? in
          guard case .scroll(let scroll) = message, scroll.momentum == .none else {
            return nil
          }
          return scroll.dy
        }
        #expect(moved == [-22, -89, -47, 0].map { Scroll.units($0) })
      }
    }

    @Test("a trackpad's scroll through the stage begun with ⌃ held on the keyboard swipes rather than scrolls")
    func keyAtStartSwipes() throws {
      try controlled { stage, sent in
        let pan = Scrolling()
        pan.keys = .control
        pan.step(.began, to: CGPoint(x: 0, y: -30), on: stage)
        pan.keys = []
        pan.step(.changed, to: CGPoint(x: 0, y: -100), on: stage)
        pan.step(.ended, to: CGPoint(x: 0, y: -100), on: stage)
        #expect(sent.all.contains(.systemAction(SystemActionRequest(.missionControl))))
        #expect(!sent.all.contains { if case .scroll = $0 { true } else { false } })
      }
    }

    @Test("a scroll begun off the picture leaves a coast under way to go on, its end still to come once")
    func offPictureKeepsCoast() throws {
      try controlled { stage, sent in
        let pan = Scrolling()
        pan.step(.began, to: CGPoint(x: 0, y: -22), on: stage)
        pan.step(.ended, to: CGPoint(x: 0, y: -22), speed: CGPoint(x: 0, y: -2_800), on: stage)
        let input = try #require(stage.pane?.input)
        _ = input.coast(at: .seconds(CACurrentMediaTime()))
        let before = sent.all.count
        let off = Scrolling()
        off.place = CGPoint(x: -50, y: -50)
        off.step(.began, to: CGPoint(x: 0, y: -10), on: stage)
        #expect(sent.all.count == before)
        #expect(input.isCoasting)
        #expect(stage.coaster.running)
        stage.coaster.stop()
      }
    }

    @Test("a swipe begun over what a zoom under way brought into sight, past the view's edge, is on the picture")
    func zoomedSwipeCounts() throws {
      try controlled { stage, sent in
        let size = stage.canvas.bounds.size
        let transform = PinchTransform.transform(
          scale: 2,
          offset: .zero,
          scrolled: stage.scroller.bounds.origin,
          size: size
        )
        stage.canvas.layer.sublayerTransform = CATransform3DMakeAffineTransform(transform)
        let pan = Scrolling()
        pan.place = CGPoint(x: size.width * 1.5, y: size.height * 0.75)
        pan.keys = .control
        pan.step(.began, to: CGPoint(x: 0, y: -30), on: stage)
        pan.step(.changed, to: CGPoint(x: 0, y: -100), on: stage)
        pan.step(.ended, to: CGPoint(x: 0, y: -100), on: stage)
        #expect(sent.all.contains(.systemAction(SystemActionRequest(.missionControl))))
      }
    }

    // Runs `body` with Studio controlled on a stage in a window of the test's own, with what it sends kept.
    private func controlled(_ body: (StageView, Recorder<InputMessage>) throws -> Void) throws {
      try UIWindow.test { window in
        let sent = Recorder<InputMessage>()
        let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
        pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
        pane.input.keyChanged(true, for: pane)
        pane.input.activeChanged(true)
        pane.room(PictureRoom(whole: room))
        pane.show(display: studio)
        pane.draw(.studio(.controlling))
        let stage = StageView(pane: pane)
        stage.frame = CGRect(origin: .zero, size: room)
        window.addSubview(stage)
        window.isHidden = false
        defer { window.isHidden = true }
        stage.update()
        stage.layoutIfNeeded()
        try #require(pane.input.controlling)
        try body(stage, sent)
      }
    }
  }

  // A trackpad's scroll as UIKit's pan gives it: its whole translation, its speed, which setting the translation sets
  // to zero, and the modifiers held, over a place given or else the middle of whatever view it is read in.
  private final class Scrolling: UIPanGestureRecognizer {
    var keys: UIKeyModifierFlags = []
    var place: CGPoint?
    private var phase = UIGestureRecognizer.State.possible
    private var travel = CGPoint.zero
    private var speed = CGPoint.zero

    init() {
      super.init(target: nil, action: nil)
    }

    // The pan moves on to `phase`, its whole translation at `travel`, and the stage reads it.
    func step(_ phase: UIGestureRecognizer.State, to travel: CGPoint, speed: CGPoint = .zero, on stage: StageView) {
      self.phase = phase
      self.travel = travel
      self.speed = speed
      stage.scrolled(self)
    }

    override var state: UIGestureRecognizer.State {
      get { phase }
      set { phase = newValue }
    }

    override var modifierFlags: UIKeyModifierFlags {
      keys
    }

    override func translation(in view: UIView?) -> CGPoint {
      travel
    }

    override func velocity(in view: UIView?) -> CGPoint {
      speed
    }

    override func setTranslation(_ translation: CGPoint, in view: UIView?) {
      travel = translation
      speed = .zero
    }

    override func location(in view: UIView?) -> CGPoint {
      place ?? CGPoint(x: view?.bounds.midX ?? 0, y: view?.bounds.midY ?? 0)
    }
  }
#endif
