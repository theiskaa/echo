#if os(iOS)
  import UIKit

  @testable import EchoMobile

  /// A trackpad's scroll as UIKit's pan gives it: its whole translation, its speed, which setting the translation sets
  /// to zero, and the modifiers held, over a place given or else the middle of whatever view it is read in.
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
