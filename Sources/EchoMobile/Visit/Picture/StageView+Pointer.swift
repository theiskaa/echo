#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView: UIPointerInteractionDelegate {
    /// The pointer's own look over the stage, and its gestures: hovering, the primary button's press held from down to
    /// up, a click of the secondary or middle button, which UIKit tells only to a tap that asks for its button, and a
    /// trackpad's pinch, which zooms the picture. Only a trackpad's or mouse's pointer: fingers have gestures of their
    /// own.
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
      gestures.click(secondary, on: self)
      gestures.click(middle, on: self)
      gestures.pointer(pinch, on: self, cutShort: true)
    }

    func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion)
      -> UIPointerStyle?
    {
      .system()
    }

    // A refresh while gliding: the part shown moves by the glide's step, kept inside the picture, and is the part
    // wanted, and the pointer, still where it rests, is over another point of the picture. At the picture's edge there
    // is nowhere left to go, and the glide ends until the pointer moves again.
    func glide(_ link: CADisplayLink) {
      glide(over: link.targetTimestamp - link.timestamp)
    }

    /// Moves the view by as far as the glide goes in `seconds`.
    ///
    /// - Parameter seconds: How long the step is.
    func glide(over seconds: Double) {
      let step = gliding.offset(over: seconds)
      let now = scroller.contentOffset
      let next = layout?.offset(CGPoint(x: now.x + step.dx, y: now.y + step.dy), room: uncovered.size) ?? now
      guard next != now else {
        endGlide()
        return
      }
      pointerMovesView()
      scroll(to: next, by: .hand)
      map.pushes(Self.way(step))
      moves(to: next, heading: Self.way(step))
      guard let pointerAt else {
        return
      }
      let point = convert(pointerAt, to: canvas)
      if fingers.pointerGlides {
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
      let at = hover.location(in: self)
      // Over the room around the picture the pointer has left it.
      guard hover.state == .began || hover.state == .changed, onPicture(at) else {
        followPointer(nil)
        return
      }
      input.move(to: pictureLocation(hover), in: canvas.bounds.size)
      followPointer(at)
    }

    @objc private func pressed(_ press: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let point = pictureLocation(press)
      let size = canvas.bounds.size
      switch press.state {
      case .began:
        let button = PointerButton.wire(press.buttonMask.rawValue)
        if button == Click.primary, input.talk?.fixWord(press.location(in: nil)) == true {
          return
        }
        heldButton = button
        click(button, at: point, in: size, by: .keyOrClick)
        macTouched()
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
      guard tap.state == .ended, let input = pane?.input else {
        return
      }
      let button = PointerButton.wire(tap.buttonMaskRequired.rawValue)
      let point = pictureLocation(tap)
      let size = canvas.bounds.size
      click(button, at: point, in: size, by: .keyOrClick)
      input.release(button, at: point, in: size)
    }

    // A trackpad's pinch zooms the picture about the pointer, whatever the mode.
    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
      zoom(pinch, about: pinch.location(in: self))
    }

    /// A trackpad's or mouse's button, or the Pencil's tip, went down at `point` of the picture: the press goes to the
    /// input, counted with a pointer's reach, and the point is where the person works, which the picture keeps clear of
    /// what covers it.
    ///
    /// - Parameters:
    ///   - button: The button's number for the wire.
    ///   - point: Where it went down, in the picture's own points.
    ///   - size: The picture's size.
    ///   - input: What pressed it.
    func click(_ button: UInt8, at point: CGPoint, in size: CGSize, by input: LastInput) {
      let time = Duration.seconds(CACurrentMediaTime())
      pane?.input.press(button, at: point, in: size, time: time, by: input, reach: ClickCount.pointerReach)
      pane?.place(point, in: size)
    }

    /// A finger dragging, or the drawn pointer it moves, near an edge of the part shown at 100% glides the picture, as
    /// the pointer's does; nil once it lifts.
    ///
    /// - Parameter point: Where it is, on the stage; nil once it lifts.
    func followFinger(_ point: CGPoint?) {
      fingers.pointerGlides = point != nil && marks.showsPointer
      followPointer(point)
    }

    // Where the pointer is on the stage, hovering, dragging or drawn, and the glide for it there, at 100% while
    // controlling; the refreshes step it while it glides.
    private func followPointer(_ point: CGPoint?) {
      pointerAt = point
      let zoomed = pane.map { StageRules.zoomed($0.zoom, shape: $0.shape) } ?? false
      let glides = zooming.isIdle && StageRules.glides(zoomed: zoomed, controlling: pane?.input.controlling == true)
      gliding = point.flatMap { glides ? EdgeGlide(pointer: $0, shown: shownRect) : nil } ?? EdgeGlide()
      if gliding.isGliding {
        glider.start(in: window?.windowScene)
      } else {
        endGlide()
      }
    }

    /// A glide ends, at the picture's edge, as the pointer leaves the edge or lifts, or as everything stops: no edge of
    /// the map shows a push, and where the glide moved the view the Mac is asked for what shows where it ended.
    func endGlide() {
      map.pushes(.zero)
      guard glider.running else {
        return
      }
      glider.stop()
      rests(at: scroller.contentOffset)
    }
  }
#endif
