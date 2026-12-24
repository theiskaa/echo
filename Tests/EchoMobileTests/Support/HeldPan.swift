#if os(iOS)
  import UIKit

  /// A pan whose finger stands where it landed, in the state a test puts it in.
  final class HeldPan: UIPanGestureRecognizer {
    /// Where the pan is in its life.
    var stands = UIGestureRecognizer.State.changed

    override var state: UIGestureRecognizer.State {
      get { stands }
      set { stands = newValue }
    }

    override func location(in view: UIView?) -> CGPoint {
      .zero
    }
  }
#endif
