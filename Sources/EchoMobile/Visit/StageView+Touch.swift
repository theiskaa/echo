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

    // A tap of one finger or two: a click there in Touch mode, with a ring where it landed, or at the drawn pointer in
    // Trackpad mode; while watching, the hint.
    @objc private func fingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended, let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let button = kind(of: tap) == .tap ? Click.primary : Click.secondary
      let time = Duration.seconds(CACurrentMediaTime())
      guard let place = input.tap(button, at: tap.location(in: canvas), in: size, time: time) else {
        return
      }
      if case .finger = place {
        ring(at: tap.location(in: self))
      } else {
        showCursor(true)
      }
      pane?.place(place.point, in: size)
    }

    // A hold of one finger or two: its button goes down at the wait's end, a drag follows the finger, with the loupe
    // over one finger's where it is, and the lift lets it up. One finger's hold follows that finger, so another
    // landing beside it doesn't move the drag to their middle.
    @objc private func fingersHeld(_ hold: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let one = kind(of: hold) == .hold
      let here = one ? firstFinger(of: hold) : hold.location(in: self)
      let point = convert(here, to: canvas)
      let now = Duration.seconds(CACurrentMediaTime())
      switch hold.state {
      case .began:
        let button = one ? Click.primary : Click.secondary
        guard let place = input.holdPressed(button, at: point, in: size, time: now) else {
          return
        }
        fingers.held = button
        fingers.track.began(at: here, time: now)
        pane?.place(place.point, in: size)
        if case .finger = place {
          showCursor(false)
          if one {
            showLoupe(fingers.loupe.pressed(at: here))
          }
        } else {
          showCursor(true)
        }
      case .changed:
        guard fingers.held != nil else {
          return
        }
        let (travel, speed) = fingers.track.moved(to: here, at: now)
        showLoupe(fingers.loupe.moved(to: here))
        switch input.holdMoved(to: point, by: travel, speed: speed, in: size) {
        case .finger:
          followFinger(here)
        case .pointer(let at):
          drawCursor()
          followFinger(convert(at, from: canvas))
        }
      case .ended, .cancelled, .failed:
        if let held = fingers.held {
          input.holdLifted(held, in: size)
        }
        fingers.held = nil
        fingers.track.ended()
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
      let at: CGPoint
      switch pan.state {
      case .began:
        showCursor(true)
        at = input.pointerPanBegan(by: travel, speed: speed, in: size, time: .seconds(CACurrentMediaTime()))
      case .changed:
        at = input.pointerPanMoved(by: travel, speed: speed, in: size)
      case .ended, .cancelled, .failed:
        input.pointerPanEnded(in: size)
        followFinger(nil)
        return
      default:
        return
      }
      drawCursor()
      followFinger(convert(at, from: canvas))
    }

    // A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    // place the picture keeps clear of the keys row; at 100% the picture scrolls to it.
    @objc private func edgeSwiped(_ pan: UIPanGestureRecognizer) {
      let size = canvas.bounds.size
      guard pan.state == .began, let edge = edgePoint(pan), let point = pane?.input.reachEdge(edge, in: size) else {
        return
      }
      pane?.place(point, in: size)
      reveal(point)
    }

    // Two fingers: Notification Center's swipe when they landed at the right edge, else a scroll of the Mac once they
    // move before they spread, coasting after a flick (``TwoFingerPan``).
    @objc private func twoFingersMoved(_ pan: UIPanGestureRecognizer) {
      let travel = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      switch pan.state {
      case .began:
        let location = pan.location(in: self)
        let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
        go(fingers.pan.began(rightEdge: edges.isNotificationCenter(landing)), pan)
        go(fingers.pan.moved(by: travel), pan)
      case .changed:
        go(fingers.pan.moved(by: travel), pan)
      case .ended:
        go(fingers.pan.lifted(cancelled: false), pan)
      case .cancelled, .failed:
        go(fingers.pan.lifted(cancelled: true), pan)
      default:
        break
      }
    }

    // A pinch of two fingers that spread before they moved switches Fit and 100% about their middle.
    @objc private func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      switch pinch.state {
      case .began, .changed:
        guard fingers.pan.pinched(pinch.scale), let scale = StageRules.scale(pinched: pinch.scale) else {
          return
        }
        switchScale(to: scale, about: pinch.location(in: self))
      case .ended, .cancelled, .failed:
        fingers.pan.pinchEnded()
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
      for step in fingers.pan.thirdFinger() {
        if case .scroll(let travel, let phase) = step {
          pane?.input.touchScroll(travel, at: .zero, picture: canvas.bounds.size, display: display, phase: phase)
        }
      }
    }

    // Two fingers' steps go: Notification Center's swipe, or the Mac's scroll, in Touch mode with the pointer going to
    // their middle as it begins; a scroll lifted after a flick coasts.
    private func go(_ steps: [TwoFingerPan.Step], _ pan: UIPanGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      for step in steps {
        switch step {
        case .swipeBegan:
          input.swipeBegan(.twoFromRightEdge)
        case .swipeMoved(let travel):
          input.swipeMoved(by: travel)
        case .swipeEnded:
          input.swipeEnded()
        case .scroll(let travel, let phase):
          input.touchScroll(travel, at: pan.location(in: canvas), picture: size, display: display, phase: phase)
          let now = Duration.seconds(CACurrentMediaTime())
          if phase == .ended, input.touchLift(pan.velocity(in: self), picture: size, display: display, at: now) {
            coaster.start(in: window?.windowScene)
          }
        }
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
      fingers.cursorGlides = point != nil && !cursorLayer.isHidden
      followPointer(point)
    }

    // Where the first of a gesture's fingers is on the stage: a hold's own finger, wherever another lands beside it.
    private func firstFinger(of gesture: UIGestureRecognizer) -> CGPoint {
      gesture.numberOfTouches > 0 ? gesture.location(ofTouch: 0, in: self) : gesture.location(in: self)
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
