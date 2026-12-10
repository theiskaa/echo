#if os(iOS)
  import EchoWire
  import UIKit

  extension StageView {
    /// The scrolls: a trackpad's two fingers, in their phases, with the coast after their lift that the refreshes
    /// step; and a mouse wheel's steps. They are the Mac's only while controlling.
    func addScrolls() {
      let fingers = UIPanGestureRecognizer(target: self, action: #selector(scrolled(_:)))
      fingers.allowedScrollTypesMask = .continuous
      let wheel = UIPanGestureRecognizer(target: self, action: #selector(wheeled(_:)))
      wheel.allowedScrollTypesMask = .discrete
      for gesture in [fingers, wheel] {
        // Scrolls only, never a touch's drag.
        gesture.allowedTouchTypes = []
        gesture.delegate = self
        addGestureRecognizer(gesture)
      }
      scrollGestures = [fingers, wheel]
      gestures += scrollGestures
    }

    /// Whether a gesture is one of the stage's scrolls.
    ///
    /// - Parameter gesture: The gesture.
    /// - Returns: Whether it is.
    func scrolls(_ gesture: UIGestureRecognizer) -> Bool {
      scrollGestures.contains { $0 === gesture }
    }

    /// A refresh while coasting: the coast's step goes, and the refreshes stop with it.
    ///
    /// - Parameter link: The refresh.
    func coast(_ link: CADisplayLink) {
      if pane?.input.coast(at: .seconds(link.timestamp)) != true {
        coaster.stop()
      }
    }

    @objc private func scrolled(_ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let translation = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      switch pan.state {
      case .began:
        coaster.stop()
        input.scroll(translation, phase: .began)
      case .changed:
        input.scroll(translation, phase: .changed)
      case .ended:
        input.scroll(translation, phase: .ended)
        if input.lift(pan.velocity(in: self), at: .seconds(CACurrentMediaTime())) {
          coaster.start(in: window?.windowScene)
        }
      case .cancelled, .failed:
        input.scroll(.zero, phase: .cancelled)
      default:
        break
      }
    }

    @objc private func wheeled(_ pan: UIPanGestureRecognizer) {
      let translation = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      guard pan.state == .began || pan.state == .changed, translation != .zero else {
        return
      }
      pane?.input.wheel(translation)
    }
  }
#endif
