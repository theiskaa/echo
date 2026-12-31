#if os(iOS)
  import UIKit

  // A pan as UIKit's behaves: setting its translation sets its velocity to zero. A test moves it on by its travel and
  // its phase, its finger where the test says.
  final class SettlingPan: UIPanGestureRecognizer {
    var travel: CGPoint
    var phase = UIGestureRecognizer.State.changed
    var at = CGPoint.zero
    private var speed: CGPoint

    init(travel: CGPoint, velocity: CGPoint) {
      self.travel = travel
      speed = velocity
      super.init(target: nil, action: nil)
    }

    override var state: UIGestureRecognizer.State {
      get { phase }
      set { phase = newValue }
    }

    override func location(in view: UIView?) -> CGPoint {
      at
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
  }
#endif
