#if os(iOS)
  import UIKit

  /// One reading of a pan as its handler runs: how far it moved since the last, and how fast it goes. The speed is read
  /// first, as setting the pan's translation back to zero for the next reading sets its speed to zero too.
  struct PanReading {
    /// How far it moved since the last reading, in the view's points.
    let travel: CGPoint
    /// How fast it goes, in the view's points a second.
    let velocity: CGPoint

    /// Reads the pan in `view`, and sets its translation back to zero for the next reading.
    ///
    /// - Parameters:
    ///   - pan: The pan.
    ///   - view: The view its points are in.
    @MainActor
    init(_ pan: UIPanGestureRecognizer, in view: UIView) {
      velocity = pan.velocity(in: view)
      travel = pan.translation(in: view)
      pan.setTranslation(.zero, in: view)
    }

    /// How fast it goes, whichever way.
    var speed: CGFloat {
      hypot(velocity.x, velocity.y)
    }
  }
#endif
