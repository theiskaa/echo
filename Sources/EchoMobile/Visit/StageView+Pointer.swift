#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView: UIPointerInteractionDelegate {
    /// The pointer's own look over the stage, and its gestures: hovering, the primary button's press held from down to
    /// up, a click of the secondary or middle button, which UIKit tells only to a tap that asks for its button, and a
    /// trackpad's pinch. Only a trackpad's or mouse's pointer: fingers have gestures of their own.
    func addPointer() {
      addInteraction(UIPointerInteraction(delegate: self))
      let hover = UIHoverGestureRecognizer(target: self, action: #selector(hovered(_:)))
      let press = UILongPressGestureRecognizer(target: self, action: #selector(pressed(_:)))
      press.minimumPressDuration = .zero
      let secondary = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
      secondary.buttonMaskRequired = .secondary
      let middle = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
      middle.buttonMaskRequired = .button(Int(Click.middle) + 1)
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
      gestures.pointer(hover, on: self, cutShort: false)
      gestures.primary(press, on: self)
      gestures.pointer(secondary, on: self, cutShort: false)
      gestures.pointer(middle, on: self, cutShort: false)
      gestures.pointer(pinch, on: self, cutShort: true)
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion)
      -> UIPointerStyle?
    {
      .system()
    }

    /// Everything the stage has under way stops: a press, a pinch or a finger's gesture in progress is cut short, a
    /// coast or glide ends, the loupe goes and the drawn pointer hides.
    func stopAll() {
      gestures.cutShort()
      heldButton = nil
      coaster.stop()
      glider.stop()
      gliding = EdgeGlide()
      marks.loupe(fingers.loupe.lifted())
      marks.endHoldRing()
      fingers = StageFingers()
      marks.showPointer(at: nil)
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
        marks.showPointer(at: point)
      } else {
        pane?.input.move(to: point, in: canvas.bounds.size)
      }
    }

    @objc private func hovered(_ hover: UIHoverGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      // One pointer at a time: the drawn one hides while the system's shows.
      marks.showPointer(at: nil)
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

    /// A finger dragging, or the drawn pointer it moves, near an edge of the part shown at 100% glides the picture, as
    /// the pointer's does; nil once it lifts.
    ///
    /// - Parameter point: Where it is, on the stage; nil once it lifts.
    func followFinger(_ point: CGPoint?) {
      fingers.cursorGlides = point != nil && marks.showsPointer
      followPointer(point)
    }

    // Where the pointer is on the stage, hovering, dragging or drawn, and the glide for it there, at 100% while
    // controlling; the refreshes step it while it glides.
    private func followPointer(_ point: CGPoint?) {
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
