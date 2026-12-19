#if os(iOS)
  import UIKit

  /// One reading of a pan as its handler runs: how far it moved since the last, and how fast it goes. Its
  /// translation is read whole and never set back (``PanTravel``), as that sets its speed to zero too, and a lift that
  /// comes with no movement of its own would then coast at none.
  struct PanReading {
    /// How far it moved since the last reading, in the view's points.
    let travel: CGPoint
    /// How fast it goes, in the view's points a second.
    let velocity: CGPoint

    /// Reads the pan in `view`, its movement since the last reading counted on `travel`.
    ///
    /// - Parameters:
    ///   - pan: The pan.
    ///   - view: The view its points are in.
    ///   - travel: The pan's readings so far, which this one moves on.
    @MainActor
    init(_ pan: UIPanGestureRecognizer, in view: UIView, travel: inout PanTravel) {
      velocity = pan.velocity(in: view)
      self.travel = travel.step(to: pan.translation(in: view), began: pan.state == .began)
    }

    /// How fast it goes, whichever way.
    var speed: CGFloat {
      hypot(velocity.x, velocity.y)
    }
  }
#endif
