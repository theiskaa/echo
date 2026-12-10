#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// Fingers on the picture: a tap, a hold and its drag, two fingers' tap, hold, scroll and pinch, three fingers' tap
    /// and swipe, a swipe in from an edge in Touch mode, and one finger moving the drawn pointer in Trackpad mode. Each
    /// takes a finger's touches alone, so a trackpad's, a mouse's and the Pencil's never reach them, and a let go cuts
    /// short whichever is under way. A finger landing ends a coast and may arm Trackpad mode's drag; one finger's hold
    /// shows its ring as it lands; and a third finger on two fingers' scroll ends the scroll there.
    func addFingers() {
      let made: [(StageGesture, Selector)] = [
        (.tap, #selector(fingersTapped(_:))),
        (.hold, #selector(fingersHeld(_:))),
        (.edgeSwipe, #selector(edgeSwiped(_:))),
        (.pointerMove, #selector(cursorPanned(_:))),
        (.twoFingerTap, #selector(fingersTapped(_:))),
        (.twoFingerHold, #selector(fingersHeld(_:))),
        (.twoFingerScroll, #selector(twoFingersMoved(_:))),
        (.pinch, #selector(fingersPinched(_:))),
        (.threeFingerTap, #selector(threeFingersTapped(_:))),
        (.threeFingerSwipe, #selector(threeFingersSwiped(_:))),
      ]
      for (kind, action) in made {
        gestures.fingers(kind, on: self, target: self, action: action)
      }
      gestures.know(picturePan: scroller.panGestureRecognizer)
      gestures.edge = { [weak self] in self?.edgePoint($0) }
      gestures.landed = { [weak self] in self?.fingerLanded($0) }
      gestures.holdTouched = { [weak self] in self?.holdTouched($0, first: $1) }
      gestures.thirdFinger = { [weak self] in self?.thirdFinger() ?? false }
    }

    // A tap of one finger or two: a click there in Touch mode, with a ring where it landed, or at the drawn pointer in
    // Trackpad mode; while watching, the hint.
    @objc private func fingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended, let input = pane?.input else {
        return
      }
      marks.endHoldRing()
      let size = canvas.bounds.size
      let button = gestures.kind(of: tap) == .tap ? Click.primary : Click.secondary
      let time = Duration.seconds(CACurrentMediaTime())
      guard let place = input.tap(button, at: tap.location(in: canvas), in: size, time: time) else {
        return
      }
      if case .finger = place {
        marks.ring(at: tap.location(in: self))
      } else {
        marks.showPointer(at: place.point)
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
      let one = gestures.kind(of: hold) == .hold
      let here = one && hold.numberOfTouches > .zero ? hold.location(ofTouch: .zero, in: self) : hold.location(in: self)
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
        if case .pointer(let at) = place {
          marks.showPointer(at: at)
        } else {
          marks.showPointer(at: nil)
          if one {
            marks.loupe(fingers.loupe.pressed(at: here))
          }
        }
      case .changed:
        guard fingers.held != nil else {
          return
        }
        let (travel, speed) = fingers.track.moved(to: here, at: now)
        marks.loupe(fingers.loupe.moved(to: here))
        switch input.holdMoved(to: point, by: travel, speed: speed, in: size) {
        case .finger:
          followFinger(here)
        case .pointer(let at):
          marks.showPointer(at: at)
          followFinger(convert(at, from: canvas))
        }
      case .ended, .cancelled, .failed:
        if let held = fingers.held {
          input.holdLifted(held, in: size)
        }
        fingers.held = nil
        fingers.track.ended()
        marks.endHoldRing()
        marks.loupe(fingers.loupe.lifted())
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
        marks.endHoldRing()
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
      marks.showPointer(at: at)
      followFinger(convert(at, from: canvas))
    }

    // A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    // place the picture keeps clear of the keys row; at 100% the picture scrolls to it.
    @objc private func edgeSwiped(_ pan: UIPanGestureRecognizer) {
      let size = canvas.bounds.size
      guard pan.state == .began, let edge = edgePoint(pan), let point = pane?.input.reachEdge(edge, in: size) else {
        return
      }
      marks.endHoldRing()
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

    // A finger landed, once for each touch: a coast ends, and Trackpad mode may drag; a finger joining another's hold
    // before it pressed ends the hold's ring.
    private func fingerLanded(_ touch: UITouch) {
      if fingers.held == nil {
        marks.endHoldRing()
      }
      pane?.input.fingerLanded(at: .seconds(touch.timestamp))
    }

    // One finger's hold took a touch: its first shows the hold's ring where its button would go down; another ends it.
    private func holdTouched(_ touch: UITouch, first: Bool) {
      guard first, let input = pane?.input else {
        marks.endHoldRing()
        return
      }
      let place = input.place(touch.location(in: canvas), in: canvas.bounds.size)
      marks.beginHoldRing(at: convert(place.point, from: canvas))
    }

    // A third finger landed on two fingers' scroll: it ends there, with no coast, and nothing more of it goes.
    private func thirdFinger() -> Bool {
      let steps = fingers.pan.thirdFinger()
      for case .scroll(let travel, let phase) in steps {
        pane?.input.touchScroll(travel, at: .zero, picture: canvas.bounds.size, display: display, phase: phase)
      }
      return !steps.isEmpty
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
          marks.endHoldRing()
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

    // The edges of the part of the picture nothing covers, on the stage.
    private var edges: EdgeReach {
      EdgeReach(picture: convert(canvas.bounds, from: canvas), shown: uncovered)
    }

    // Where the Mac's pointer goes for a swipe in from an edge, as its pan begins: nil for one that didn't land in a
    // band, or moves along or out of it.
    private func edgePoint(_ pan: UIPanGestureRecognizer) -> CGPoint? {
      let travel = pan.translation(in: self)
      let location = pan.location(in: self)
      return edges.reach(from: CGPoint(x: location.x - travel.x, y: location.y - travel.y), moving: travel)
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
  }
#endif
