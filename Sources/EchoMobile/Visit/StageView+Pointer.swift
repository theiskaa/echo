#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView: UIPointerInteractionDelegate, UIGestureRecognizerDelegate {
    // How far a pinch goes before it switches: past this share of its start, out or in.
    private static let pinchSwitch: CGFloat = 1.25

    /// The pointer's own look over the stage, and its gestures: hovering, pressing any of its buttons, and a trackpad's
    /// pinch. Only a trackpad's or mouse's pointer, so a finger does nothing here yet.
    func addPointer() {
      addInteraction(UIPointerInteraction(delegate: self))
      let pointer = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
      let hover = UIHoverGestureRecognizer(target: self, action: #selector(hovered(_:)))
      let press = UILongPressGestureRecognizer(target: self, action: #selector(pressed(_:)))
      press.minimumPressDuration = .zero
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
      for gesture in [hover, press, pinch] {
        gesture.allowedTouchTypes = pointer
        gesture.delegate = self
        addGestureRecognizer(gesture)
      }
      gestures += [press, pinch]
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion)
      -> UIPointerStyle?
    {
      .system()
    }

    // The stage's gestures run beside each other and beside the scroll view's.
    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
      true
    }

    // The scrolls are the Mac's only while controlling; otherwise the scroll view's own.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      guard scrolls(gestureRecognizer) else {
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
      }
      return pane?.input.controlling == true
    }

    /// Everything the stage has under way stops: a press or pinch in progress is cut short, and a coast or glide ends.
    func stopAll() {
      for gesture in gestures where gesture.isEnabled {
        gesture.isEnabled = false
        gesture.isEnabled = true
      }
      heldButton = nil
      coaster.stop()
      glider.stop()
      gliding = EdgeGlide()
    }

    /// Switches between Fit and 100% about a point: at 100% the picture's point under it stays there. A trackpad's
    /// pinch switches about the pointer.
    ///
    /// - Parameters:
    ///   - scale: Fit or 100%.
    ///   - centre: The point, on the stage.
    func switchScale(to scale: ViewerScale, about centre: CGPoint) {
      guard let pane, pane.scale != scale else {
        return
      }
      let size = canvas.bounds.size
      if scale == .actual, size.width > 0, size.height > 0 {
        let point = convert(centre, to: canvas)
        anchor = (CGPoint(x: point.x / size.width, y: point.y / size.height), centre)
      }
      pane.pick(scale)
    }

    // A refresh while gliding: the part shown moves by the glide's step, kept inside the picture, and the pointer,
    // still where it rests, is over another point of the picture.
    func glide(_ link: CADisplayLink) {
      let step = gliding.offset(over: link.targetTimestamp - link.timestamp)
      let inset = scroller.contentInset
      let size = scroller.contentSize
      var offset = scroller.contentOffset
      offset.x = min(max(offset.x + step.dx, -inset.left), max(-inset.left, size.width - bounds.width + inset.right))
      offset.y = min(max(offset.y + step.dy, -inset.top), max(-inset.top, size.height - bounds.height + inset.bottom))
      guard offset != scroller.contentOffset else {
        return
      }
      scroller.contentOffset = offset
      if let hovering {
        pane?.input.move(to: convert(hovering, to: canvas), in: canvas.bounds.size)
      }
    }

    @objc private func hovered(_ hover: UIHoverGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      switch hover.state {
      case .began, .changed:
        let point = hover.location(in: self)
        hovering = point
        input.move(to: hover.location(in: canvas), in: canvas.bounds.size)
        followPointer(point)
      default:
        hovering = nil
        followPointer(nil)
      }
    }

    @objc private func pressed(_ press: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let point = press.location(in: canvas)
      let size = canvas.bounds.size
      switch press.state {
      case .began:
        let button = Self.button(press.buttonMask)
        heldButton = button
        input.press(button, at: point, in: size, time: .seconds(CACurrentMediaTime()))
      case .changed:
        input.move(to: point, in: size)
        followPointer(press.location(in: self))
      case .ended, .cancelled, .failed:
        if let button = heldButton {
          input.release(button, at: point, in: size)
        }
        heldButton = nil
      default:
        break
      }
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
      guard pinch.state == .changed else {
        return
      }
      if pinch.scale >= Self.pinchSwitch {
        switchScale(to: .actual, about: pinch.location(in: self))
      } else if pinch.scale <= 1 / Self.pinchSwitch {
        switchScale(to: .fit, about: pinch.location(in: self))
      }
    }

    // The glide for the pointer resting at `point`, at 100% while controlling; the refreshes step it while it glides.
    private func followPointer(_ point: CGPoint?) {
      let glides = pane?.input.controlling == true && pane?.scale == .actual && pane?.shape != nil
      gliding = point.flatMap { glides ? EdgeGlide(pointer: $0, shown: shownRect) : nil } ?? EdgeGlide()
      if gliding.isGliding {
        glider.start(in: window?.windowScene)
      } else {
        glider.stop()
      }
    }

    // The wire's button for the buttons UIKit says are pressed: the primary, the secondary, else the middle.
    private static func button(_ mask: UIEvent.ButtonMask) -> UInt8 {
      if mask.contains(.primary) {
        return Click.primary
      }
      return mask.contains(.secondary) ? Click.primary + 1 : Click.primary + 2
    }
  }
#endif
