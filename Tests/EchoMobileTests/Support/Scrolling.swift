#if os(iOS)
  import UIKit

  @testable import EchoMobile

  /// A scroll as UIKit's pan gives it, a trackpad's or two fingers' on the glass: its whole translation, its speed,
  /// which setting the translation sets to zero, and the modifiers held, over a place given or else the middle of
  /// whatever view it is read in.
  final class Scrolling: UIPanGestureRecognizer {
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

    // Two fingers that landed about `middle` of the stage scroll up by `far`, told by their samples, after whatever
    // `first` does between their landing and their move, and lift `rest` after it, or a third finger lands beside them.
    func fingers(
      landedAt middle: CGPoint,
      on stage: StageView,
      up far: CGFloat = 30,
      resting rest: Duration = .zero,
      joined: Bool = false,
      first: () -> Void = {}
    ) {
      _ = stage.fingers.gestures.landed(at: .zero)
      _ = stage.fingers.gestures.landed(at: .zero)
      let moved = CGPoint(x: middle.x, y: middle.y - far)
      let settled = FingerCount.settle + .milliseconds(10)
      stage.fingerWatch?.paired(middle, 80, .zero)
      first()
      stage.fingerWatch?.paired(moved, 80, settled)
      travel = CGPoint(x: 0, y: -far)
      stage.fingers.gestures.travelled(by: travel, at: settled)
      phase = .began
      stage.twoFingersMoved(self)
      guard !joined else {
        stage.fingerWatch?.landed(settled + rest)
        return
      }
      for _ in 0..<2 {
        stage.fingers.gestures.lifted(at: settled + rest)
      }
      phase = .ended
      stage.twoFingersMoved(self)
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
