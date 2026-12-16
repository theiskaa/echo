#if os(iOS)
  import EchoFront
  import EchoWire
  import UIKit

  extension StageView {
    /// The scrolls: a trackpad's two fingers, in their phases, with the coast after their lift that the refreshes
    /// step, or a system swipe when they begin with the key chosen for it held; and a mouse wheel's steps. They are
    /// the Mac's only while controlling; while watching, either with ⌘ zooms the picture about the pointer, to its end,
    /// even if control starts meanwhile.
    func addScrolls() {
      let fingers = UIPanGestureRecognizer(target: self, action: #selector(scrolled(_:)))
      fingers.allowedScrollTypesMask = .continuous
      let wheel = UIPanGestureRecognizer(target: self, action: #selector(wheeled(_:)))
      wheel.allowedScrollTypesMask = .discrete
      gestures.scroll(fingers, on: self)
      gestures.scroll(wheel, on: self)
    }

    /// A refresh while coasting: the coast's step goes, and the refreshes stop with it.
    ///
    /// - Parameter link: The refresh.
    func coast(_ link: CADisplayLink) {
      if pane?.input.coast(at: .seconds(link.timestamp)) != true {
        coaster.stop()
      }
    }

    /// A trackpad's two fingers scrolled, read from the pan's whole translation.
    ///
    /// - Parameter pan: The scroll's pan.
    @objc func scrolled(_ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let reading = PanReading(pan, in: self, travel: &scrollTravel)
      let translation = reading.travel
      guard !zooms(pan, scrolled: translation.y, controlling: input.controlling) else {
        return
      }
      let point = pictureLocation(pan)
      let size = canvas.bounds.size
      switch pan.state {
      case .began:
        let held = ModifierKeys.modifiers(pan.modifierFlags.rawValue)
        input.scroll(translation, phase: .began, at: point, in: size, holding: held)
        // A scroll that began off the picture leaves a coast under way to go on; any other ended it, its end sent.
        if !input.isCoasting {
          coaster.stop()
        }
      case .changed:
        input.scroll(translation, phase: .changed, at: point, in: size)
      case .ended:
        input.scroll(translation, phase: .ended, at: point, in: size)
        if input.lift(reading.velocity, at: .seconds(CACurrentMediaTime())) {
          coaster.start(in: window?.windowScene)
        }
      case .cancelled, .failed:
        input.scroll(.zero, phase: .cancelled, at: point, in: size)
      default:
        break
      }
    }

    @objc private func wheeled(_ pan: UIPanGestureRecognizer) {
      let translation = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      guard !zooms(pan, scrolled: translation.y, controlling: pane?.input.controlling == true) else {
        return
      }
      guard pan.state == .began || pan.state == .changed else {
        return
      }
      let point = pictureLocation(pan)
      pane?.input.wheel(translation, at: point, begins: pan.state == .began, in: canvas.bounds.size)
    }

    /// Where a trackpad's, a mouse's or the Pencil's gesture is on the picture as it shows now: through the transform
    /// a zoom under way or settling shows the picture by, so one over what the zoom brought into sight is on it.
    ///
    /// - Parameter gesture: The gesture.
    /// - Returns: Its point, in the picture's own points.
    func pictureLocation(_ gesture: UIGestureRecognizer) -> CGPoint {
      PinchTransform.point(
        under: gesture.location(in: canvas),
        of: CATransform3DGetAffineTransform(canvas.layer.sublayerTransform),
        size: canvas.bounds.size
      )
    }

    // A scroll that began with ⌘ while watching, as ``ScrollRoute`` says, zooms the picture about the pointer until it
    // ends, whatever control does meanwhile, so its end always ends the zoom.
    private func zooms(_ pan: UIPanGestureRecognizer, scrolled: CGFloat, controlling: Bool) -> Bool {
      if pan.state == .began {
        let held = ModifierKeys.modifiers(pan.modifierFlags.rawValue)
        scrollZooms = ScrollRoute(controlling: controlling, held: held) == .zoom
      }
      guard scrollZooms else {
        return false
      }
      zoom(pan.state, scrolled: scrolled, about: pan.location(in: self))
      if pan.state != .began, pan.state != .changed {
        scrollZooms = false
      }
      return true
    }
  }
#endif
