#if os(iOS)
  import UIKit

  // A pinch as a test holds it: its phase, how far it has spread, how fast, and where its fingers' middle is.
  final class HeldPinch: UIPinchGestureRecognizer {
    var phase = UIGestureRecognizer.State.began
    var spread: CGFloat = 1
    var pace: CGFloat = .zero
    var middle: CGPoint = .zero

    override var state: UIGestureRecognizer.State {
      get { phase }
      set { phase = newValue }
    }

    override var scale: CGFloat {
      get { spread }
      set { spread = newValue }
    }

    override var velocity: CGFloat {
      pace
    }

    override func location(in view: UIView?) -> CGPoint {
      middle
    }
  }
#endif
