#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView: UIPointerInteractionDelegate, UIGestureRecognizerDelegate {
    /// The pointer's own look over the stage, and its gestures: hovering, the primary button's press held from down to
    /// up, a click of the secondary or middle button, which UIKit tells only to a tap that asks for its button, and a
    /// trackpad's pinch. Only a trackpad's or mouse's pointer: fingers have gestures of their own.
    func addPointer() {
      addInteraction(UIPointerInteraction(delegate: self))
      let pointer = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
      let hover = UIHoverGestureRecognizer(target: self, action: #selector(hovered(_:)))
      let press = UILongPressGestureRecognizer(target: self, action: #selector(pressed(_:)))
      press.minimumPressDuration = .zero
      let secondary = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
      secondary.buttonMaskRequired = .secondary
      let middle = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
      middle.buttonMaskRequired = .button(Int(Click.middle) + 1)
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
      for gesture in [hover, press, secondary, middle, pinch] {
        gesture.allowedTouchTypes = pointer
        gesture.delegate = self
        addGestureRecognizer(gesture)
      }
      primaryPress = press
      gestures += [press, pinch]
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion)
      -> UIPointerStyle?
    {
      .system()
    }

    // The stage's gestures run beside each other and beside the scroll view's as their order says: a trackpad's or
    // mouse's beside any, and fingers' as each pair's order is.
    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.together(kind(of: gestureRecognizer), kind(of: other))
    }

    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRequireFailureOf other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.waits(kind(of: gestureRecognizer), for: kind(of: other))
    }

    // The scroll view's pan is its own delegate's, so the edge swipe says the pan waits for it.
    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.waits(kind(of: other), for: kind(of: gestureRecognizer))
    }

    // A finger landing, once for each touch, ends a coast and may arm Trackpad mode's drag; on two fingers' scroll it
    // is a third, which ends the scroll there.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
      guard touch.type == .direct, let input = pane?.input else {
        return true
      }
      let landed = Duration.seconds(touch.timestamp)
      if fingers.landed != landed {
        fingers.landed = landed
        input.fingerLanded(at: landed)
      }
      if kind(of: gestureRecognizer) == .twoFingerScroll, fingers.pan.state == .scrolling {
        thirdFinger()
        return false
      }
      return true
    }

    // The primary button's press takes only the primary button's, so a secondary or middle click is the tap's alone.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool {
      guard gestureRecognizer === primaryPress else {
        return true
      }
      return event.buttonMask.isEmpty || event.buttonMask == .primary
    }

    // The scrolls are the Mac's only while controlling; otherwise the scroll view's own. Two fingers pinch only as two,
    // and a swipe in from an edge only from its band, inward.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      if scrolls(gestureRecognizer) {
        return pane?.input.controlling == true
      }
      switch kind(of: gestureRecognizer) {
      case .pinch:
        return gestureRecognizer.numberOfTouches == StageGesture.pinch.fingers
      case .edgeSwipe:
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return edgePoint(pan) != nil
      default:
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
      }
    }

    /// Everything the stage has under way stops: a press, a pinch or a finger's gesture in progress is cut short, a
    /// coast or glide ends, the loupe goes and the drawn pointer hides.
    func stopAll() {
      for gesture in gestures where gesture.isEnabled {
        gesture.isEnabled = false
        gesture.isEnabled = true
      }
      heldButton = nil
      coaster.stop()
      glider.stop()
      gliding = EdgeGlide()
      showLoupe(fingers.loupe.lifted())
      fingers = StageFingers()
      showCursor(false)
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
    // still where it rests, is over another point of the picture. At the picture's edge there is nowhere left to go,
    // and the refreshes stop until the pointer moves again.
    func glide(_ link: CADisplayLink) {
      let step = gliding.offset(over: link.targetTimestamp - link.timestamp)
      let now = scroller.contentOffset
      let next = layout?.offset(CGPoint(x: now.x + step.dx, y: now.y + step.dy), room: uncovered.size) ?? now
      guard next != now else {
        glider.stop()
        return
      }
      scroller.contentOffset = next
      guard let pointerAt else {
        return
      }
      let point = convert(pointerAt, to: canvas)
      if fingers.cursorGlides {
        pane?.input.pointerGlided(to: point, in: canvas.bounds.size)
        drawCursor()
      } else {
        pane?.input.move(to: point, in: canvas.bounds.size)
      }
    }

    @objc private func hovered(_ hover: UIHoverGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      // One pointer at a time: the drawn one hides while the system's shows.
      showCursor(false)
      switch hover.state {
      case .began, .changed:
        input.move(to: hover.location(in: canvas), in: canvas.bounds.size)
        followPointer(hover.location(in: self))
      default:
        followPointer(nil)
      }
    }

    @objc private func pressed(_ press: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let point = press.location(in: canvas)
      let size = canvas.bounds.size
      #if DEBUG
        StageTrace.write("press \(press.state.rawValue) mask \(press.buttonMask.rawValue) at \(CACurrentMediaTime())")
      #endif
      switch press.state {
      case .began:
        let button = PointerButton.wire(press.buttonMask.rawValue)
        heldButton = button
        click(button, at: point, in: size)
      case .changed:
        input.move(to: point, in: size)
        followPointer(press.location(in: self))
      case .ended, .cancelled, .failed:
        if let button = heldButton {
          input.release(button, at: point, in: size)
        }
        heldButton = nil
        followPointer(nil)
      default:
        break
      }
    }

    // A click of the secondary or middle button, told once it is let go: its down and up go together, counted as a
    // Mac counts clicks.
    @objc private func tapped(_ tap: UITapGestureRecognizer) {
      #if DEBUG
        StageTrace.write("tap \(tap.state.rawValue) mask \(tap.buttonMaskRequired.rawValue) at \(CACurrentMediaTime())")
      #endif
      guard tap.state == .ended, let input = pane?.input else {
        return
      }
      let button = PointerButton.wire(tap.buttonMaskRequired.rawValue)
      let point = tap.location(in: canvas)
      let size = canvas.bounds.size
      click(button, at: point, in: size)
      input.release(button, at: point, in: size)
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
      guard pinch.state == .changed else {
        return
      }
      if let scale = StageRules.scale(pinched: pinch.scale) {
        switchScale(to: scale, about: pinch.location(in: self))
      }
    }

    // A trackpad's or mouse's button went down at `point` of the picture: the press goes to the input, and the point is
    // where the person works, which the picture keeps clear of what covers it.
    private func click(_ button: UInt8, at point: CGPoint, in size: CGSize) {
      pane?.input.press(button, at: point, in: size, time: .seconds(CACurrentMediaTime()), by: .keyOrClick)
      pane?.place(point, in: size)
    }

    /// Where the pointer is on the stage, hovering, dragging or drawn, and the glide for it there, at 100% while
    /// controlling; the refreshes step it while it glides.
    ///
    /// - Parameter point: Where it is, on the stage; nil once it is gone.
    func followPointer(_ point: CGPoint?) {
      pointerAt = point
      let actual = pane.map { StageRules.atActualSize($0.scale, shape: $0.shape) } ?? false
      let glides = StageRules.glides(actual: actual, controlling: pane?.input.controlling == true)
      gliding = point.flatMap { glides ? EdgeGlide(pointer: $0, shown: shownRect) : nil } ?? EdgeGlide()
      if gliding.isGliding {
        glider.start(in: window?.windowScene)
      } else {
        glider.stop()
      }
    }

  }
#endif
