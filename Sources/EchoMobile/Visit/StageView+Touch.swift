#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// Fingers on the picture: a tap, a hold and its drag, two fingers' tap, hold, scroll and pinch, three fingers' tap
    /// and swipe, a swipe in from an edge in Touch mode, and one finger moving the drawn pointer in Trackpad mode. Each
    /// takes a finger's touches alone, so a trackpad's, a mouse's and the Pencil's never reach them, and a let go cuts
    /// short whichever is under way.
    func addFingers() {
      let made: [(UIGestureRecognizer, StageGesture)] = [
        (taps(.tap, #selector(fingersTapped(_:))), .tap),
        (holds(.hold, #selector(fingersHeld(_:))), .hold),
        (pans(.edgeSwipe, #selector(edgeSwiped(_:))), .edgeSwipe),
        (pans(.pointerMove, #selector(cursorPanned(_:))), .pointerMove),
        (taps(.twoFingerTap, #selector(fingersTapped(_:))), .twoFingerTap),
        (holds(.twoFingerHold, #selector(fingersHeld(_:))), .twoFingerHold),
        (pans(.twoFingerScroll, #selector(twoFingersMoved(_:))), .twoFingerScroll),
        (UIPinchGestureRecognizer(target: self, action: #selector(fingersPinched(_:))), .pinch),
        (taps(.threeFingerTap, #selector(threeFingersTapped(_:))), .threeFingerTap),
        (pans(.threeFingerSwipe, #selector(threeFingersSwiped(_:))), .threeFingerSwipe),
      ]
      for (gesture, kind) in made {
        gesture.allowedTouchTypes = Self.fingers
        gesture.delegate = self
        addGestureRecognizer(gesture)
        kinds[ObjectIdentifier(gesture)] = kind
      }
      kinds[ObjectIdentifier(scroller.panGestureRecognizer)] = .pictureScroll
      fingerGestures = made.map(\.0)
      gestures += fingerGestures
    }

    /// What a gesture does, as ``GestureOrder`` orders it: one the stage made for fingers or the scroll view's pan,
    /// else a trackpad's or mouse's, or the system's, which run beside every other.
    ///
    /// - Parameter gesture: The gesture.
    /// - Returns: What it does.
    func kind(of gesture: UIGestureRecognizer) -> StageGesture {
      kinds[ObjectIdentifier(gesture)] ?? .pointerDevice
    }

    /// Turns the fingers' gestures on and off as control and how fingers point say: while watching only the tap that
    /// shows the hint and the pinch; while controlling, the edge swipe in Touch mode and the pointer's move in
    /// Trackpad mode. The drawn pointer goes in Touch mode and while watching.
    ///
    /// - Parameter mode: How fingers point.
    func point(_ mode: TouchMode) {
      let controlling = pane?.input.controlling == true
      for gesture in fingerGestures {
        let on = GestureOrder.isOn(kind(of: gesture), controlling: controlling, mode: mode)
        if gesture.isEnabled != on {
          gesture.isEnabled = on
        }
      }
      if mode == .touch || !controlling {
        showCursor(false)
      }
      scrollsItself()
    }

    /// The edges of the part of the picture nothing covers, on the stage.
    var edges: EdgeReach {
      EdgeReach(picture: convert(canvas.bounds, from: canvas), shown: uncovered)
    }

    /// Where the Mac's pointer goes for a swipe in from an edge, as its pan begins: nil for one that didn't land in a
    /// band, or moves along or out of it.
    ///
    /// - Parameter pan: The swipe's pan.
    /// - Returns: The edge's point, in the picture's own points.
    func edgePoint(_ pan: UIPanGestureRecognizer) -> CGPoint? {
      let travel = pan.translation(in: self)
      let location = pan.location(in: self)
      return edges.reach(from: CGPoint(x: location.x - travel.x, y: location.y - travel.y), moving: travel)
    }

    // A tap of one finger or two: a click there in Touch mode, at the drawn pointer in Trackpad mode, with a ring
    // where it landed in Touch mode; while watching, the hint.
    @objc private func fingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended, let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let landed = tap.location(in: canvas)
      let button = kind(of: tap) == .tap ? Click.primary : Click.secondary
      input.tap(button, at: landed, in: size, time: .seconds(CACurrentMediaTime()))
      guard input.controlling else {
        return
      }
      if input.touchMode == .trackpad {
        showCursor(true)
        pane?.place(input.cursorPoint(in: size), in: size)
      } else {
        ring(at: tap.location(in: self))
        pane?.place(landed, in: size)
      }
    }

    // A hold of one finger or two: its button goes down at the wait's end, a drag follows the finger, with the loupe
    // over one finger's in Touch mode, and the lift lets it up.
    @objc private func fingersHeld(_ hold: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let point = hold.location(in: canvas)
      let here = hold.location(in: self)
      let now = Duration.seconds(CACurrentMediaTime())
      switch hold.state {
      case .began:
        let button = kind(of: hold) == .hold ? Click.primary : Click.secondary
        fingers.held = button
        fingers.holdAt = (here, now)
        input.holdPressed(button, at: point, in: size, time: now)
        guard input.controlling else {
          return
        }
        let trackpad = input.touchMode == .trackpad
        pane?.place(trackpad ? input.cursorPoint(in: size) : point, in: size)
        showCursor(trackpad)
        if button == Click.primary {
          showLoupe(fingers.loupe.pressed(at: here, mode: input.touchMode))
        }
      case .changed:
        guard let last = fingers.holdAt else {
          return
        }
        let travel = CGPoint(x: here.x - last.point.x, y: here.y - last.point.y)
        let seconds = (now - last.time) / .seconds(1)
        let speed = seconds > 0 ? hypot(travel.x, travel.y) / seconds : .zero
        fingers.holdAt = (here, now)
        input.holdMoved(to: point, by: travel, speed: speed, in: size)
        showLoupe(fingers.loupe.moved(to: here))
        if input.touchMode == .trackpad {
          drawCursor()
          followFinger(convert(input.cursorPoint(in: size), from: canvas))
        } else {
          followFinger(here)
        }
      case .ended, .cancelled, .failed:
        if let held = fingers.held {
          input.holdLifted(held, at: point, in: size)
        }
        fingers.held = nil
        fingers.holdAt = nil
        showLoupe(fingers.loupe.lifted())
        followFinger(nil)
      default:
        break
      }
    }

    // One finger in Trackpad mode moves the drawn pointer, farther when fast; landing soon after a tap, it drags.
    @objc private func cursorPanned(_ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let travel = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      let velocity = pan.velocity(in: self)
      let speed = hypot(velocity.x, velocity.y)
      switch pan.state {
      case .began:
        showCursor(true)
        if fingers.armed {
          fingers.dragging = true
          input.holdPressed(Click.primary, at: .zero, in: size, time: .seconds(CACurrentMediaTime()), armed: true)
        }
        input.cursorMoved(by: travel, speed: speed, in: size)
      case .changed:
        input.cursorMoved(by: travel, speed: speed, in: size)
      case .ended, .cancelled, .failed:
        if fingers.dragging {
          input.holdLifted(Click.primary, at: .zero, in: size)
        }
        fingers.dragging = false
        fingers.armed = false
        followFinger(nil)
        return
      default:
        return
      }
      drawCursor()
      followFinger(convert(input.cursorPoint(in: size), from: canvas))
    }

    // A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    // place the picture keeps clear of the keys row; at 100% the picture scrolls to it.
    @objc private func edgeSwiped(_ pan: UIPanGestureRecognizer) {
      guard pan.state == .began, let input = pane?.input, let point = edgePoint(pan) else {
        return
      }
      let size = canvas.bounds.size
      input.reachEdge(point, in: size)
      pane?.place(point, in: size)
      reveal(point)
    }

    // Two fingers: a scroll of the Mac, unless they began near the right edge, which is Notification Center's swipe,
    // or spread first, which is the pinch's.
    @objc private func twoFingersMoved(_ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let travel = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      if pan.state == .began {
        let location = pan.location(in: self)
        let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
        fingers.pairTravel = .zero
        fingers.scrolling = false
        fingers.scrollEnded = false
        fingers.rightEdge = edges.isNotificationCenter(landing)
        if fingers.rightEdge {
          input.swipeBegan(.twoFromRightEdge)
        }
      }
      fingers.pairTravel.x += travel.x
      fingers.pairTravel.y += travel.y
      switch pan.state {
      case .began, .changed:
        if fingers.rightEdge {
          input.swipeMoved(by: fingers.pairTravel)
        } else if !fingers.scrollEnded, fingers.pair.moved(fingers.pairTravel) == .scroll {
          scroll(fingers.scrolling ? travel : fingers.pairTravel, pan, phase: fingers.scrolling ? .changed : .began)
          fingers.scrolling = true
        }
      case .ended:
        endPair(pan, phase: .ended)
      case .cancelled, .failed:
        endPair(pan, phase: .cancelled)
      default:
        break
      }
    }

    // A pinch of two fingers that spread before they moved switches Fit and 100% about their middle.
    @objc private func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      switch pinch.state {
      case .began, .changed:
        guard fingers.pair.pinched(pinch.scale) == .pinch, let scale = StageRules.scale(pinched: pinch.scale) else {
          return
        }
        switchScale(to: scale, about: pinch.location(in: self))
      case .ended, .cancelled, .failed:
        fingers.pair.lifted()
      default:
        break
      }
    }

    // Three fingers' tap: Look Up.
    @objc private func threeFingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended else {
        return
      }
      pane?.input.lookUp(at: tap.location(in: canvas), in: canvas.bounds.size)
    }

    // Three fingers' swipe: the desktops, Mission Control and the app's windows, by its travel in the window, so the
    // picture's scale and scrolling don't change it.
    @objc private func threeFingersSwiped(_ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      switch pan.state {
      case .began:
        input.swipeBegan(.three)
        input.swipeMoved(by: pan.translation(in: nil))
      case .changed:
        input.swipeMoved(by: pan.translation(in: nil))
      case .ended, .cancelled, .failed:
        input.swipeEnded()
      default:
        break
      }
    }

    /// A third finger landed on two fingers' scroll: it ends there, with no coast, and nothing more of it goes.
    func thirdFinger() {
      guard fingers.scrolling, !fingers.scrollEnded else {
        return
      }
      fingers.scrollEnded = true
      pane?.input.touchScroll(.zero, at: .zero, picture: canvas.bounds.size, display: display, phase: .ended)
    }

    // Two fingers' scroll goes on: in Touch mode the pointer goes to their middle as it begins.
    private func scroll(_ travel: CGPoint, _ pan: UIPanGestureRecognizer, phase: ScrollPhase) {
      let size = canvas.bounds.size
      pane?.input.touchScroll(travel, at: pan.location(in: canvas), picture: size, display: display, phase: phase)
    }

    // Two fingers lifted or were taken: their swipe ends, or their scroll ends, coasting after a flick, and the next
    // two decide again whether they pinch or scroll.
    private func endPair(_ pan: UIPanGestureRecognizer, phase: ScrollPhase) {
      fingers.pair.lifted()
      if fingers.rightEdge {
        pane?.input.swipeEnded()
        return
      }
      guard fingers.scrolling, !fingers.scrollEnded, let input = pane?.input else {
        return
      }
      fingers.scrolling = false
      let size = canvas.bounds.size
      input.touchScroll(.zero, at: .zero, picture: size, display: display, phase: phase)
      let now = Duration.seconds(CACurrentMediaTime())
      if phase == .ended, input.touchLift(pan.velocity(in: self), picture: size, display: display, at: now) {
        coaster.start(in: window?.windowScene)
      }
    }

    // The shown display's size in the Mac's points, which two fingers' scroll is scaled to: the picture's own size
    // until the Mac says.
    private var display: CGSize {
      pane?.points ?? canvas.bounds.size
    }

    // At 100% the picture scrolls to the edge a swipe reached, so what the Mac shows there is in sight.
    private func reveal(_ point: CGPoint) {
      guard let layout, !layout.roundsPicture else {
        return
      }
      let size = canvas.bounds.size
      var wanted = scroller.contentOffset
      if point.x <= .zero {
        wanted.x = -size.width
      } else if point.x >= size.width {
        wanted.x = size.width
      }
      if point.y <= .zero {
        wanted.y = -size.height
      } else if point.y >= size.height {
        wanted.y = size.height
      }
      scroller.setContentOffset(layout.offset(wanted, room: uncovered.size), animated: true)
    }

    // A finger dragging, or the drawn pointer it moves, near an edge of the part shown at 100% glides the picture, as
    // the pointer's does; nil once it lifts.
    private func followFinger(_ point: CGPoint?) {
      fingers.cursorGlides = point != nil && pane?.input.touchMode == .trackpad
      followPointer(point)
    }

    private func taps(_ kind: StageGesture, _ action: Selector) -> UITapGestureRecognizer {
      let tap = UITapGestureRecognizer(target: self, action: action)
      tap.numberOfTouchesRequired = kind.fingers ?? 1
      return tap
    }

    private func holds(_ kind: StageGesture, _ action: Selector) -> UILongPressGestureRecognizer {
      let hold = UILongPressGestureRecognizer(target: self, action: action)
      hold.numberOfTouchesRequired = kind.fingers ?? 1
      hold.minimumPressDuration = StageGesture.holdTime / .seconds(1)
      hold.allowableMovement = StageGesture.holdSlack
      return hold
    }

    private func pans(_ kind: StageGesture, _ action: Selector) -> UIPanGestureRecognizer {
      let pan = UIPanGestureRecognizer(target: self, action: action)
      pan.minimumNumberOfTouches = kind.fingers ?? 1
      pan.maximumNumberOfTouches = kind.fingers ?? 1
      return pan
    }
  }
#endif
