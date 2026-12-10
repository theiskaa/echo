#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// Fingers on the picture: a tap, a hold and its drag, two fingers' tap, hold, scroll and pinch, three fingers' tap
    /// and swipe, a swipe in from an edge in Touch mode, and one finger moving the drawn pointer in Trackpad mode. Each
    /// takes a finger's touches alone, so a trackpad's, a mouse's and the Pencil's never reach them, and a let go cuts
    /// short whichever is under way. A finger landing ends a coast and may arm Trackpad mode's drag, and one finger's
    /// hold shows its ring as it lands. Every finger is watched from landing to lift (``FingerWatch``), and which
    /// gesture acts, and what it sends, is the fingers' count's to say (``FingerGestures``): the stage only tells it
    /// what its gestures see and carries out its steps.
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
      let watch = FingerWatch(target: nil, action: nil)
      watch.landed = { [weak self] in self?.fingerCounted(at: $0) }
      watch.travelled = { [weak self] in self?.fingers.gestures.travelled(by: $0, at: $1) }
      watch.lifted = { [weak self] in self?.fingers.gestures.lifted(at: $0) }
      gestures.watch(watch, on: self)
    }

    // A tap of one finger or two: a click there in Touch mode, with a ring where it landed, or at the drawn pointer in
    // Trackpad mode; while watching, the hint. Only the tap of as many fingers as were down acts.
    @objc private func fingersTapped(_ tap: UITapGestureRecognizer) {
      let kind = gestures.kind(of: tap)
      guard tap.state == .ended, fingers.gestures.taps(kind.fingers ?? 1), let input = pane?.input else {
        return
      }
      marks.endHoldRing()
      let size = canvas.bounds.size
      let button = kind == .tap ? Click.primary : Click.secondary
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
    // over one finger's where it is, and the lift lets it up, as does another finger landing beside it.
    @objc private func fingersHeld(_ hold: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let kind = gestures.kind(of: hold)
      let one = kind == .hold
      let here = one && hold.numberOfTouches > .zero ? hold.location(ofTouch: .zero, in: self) : hold.location(in: self)
      let point = convert(here, to: canvas)
      let now = Duration.seconds(CACurrentMediaTime())
      switch hold.state {
      case .began:
        let button = one ? Click.primary : Click.secondary
        guard fingers.gestures.holdPressed(kind.fingers ?? 1),
          let place = input.holdPressed(button, at: point, in: size, time: now)
        else {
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
        fingers.gestures.holdLifted()
        endHold()
      default:
        break
      }
    }

    // One finger in Trackpad mode moves the drawn pointer, farther when fast; landing soon after a tap, it drags.
    @objc private func cursorPanned(_ pan: UIPanGestureRecognizer) {
      let travel = pan.translation(in: self)
      pan.setTranslation(.zero, in: self)
      switch pan.state {
      case .began, .changed:
        carry(fingers.gestures.pointerPanned(by: travel), pan)
      case .ended:
        carry(fingers.gestures.pointerPanEnded(cancelled: false), pan)
      case .cancelled, .failed:
        carry(fingers.gestures.pointerPanEnded(cancelled: true), pan)
      default:
        break
      }
    }

    // A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    // place the picture keeps clear of a keyboard; at 100% the picture scrolls to it.
    @objc private func edgeSwiped(_ pan: UIPanGestureRecognizer) {
      switch pan.state {
      case .began:
        if let edge = edgePoint(pan) {
          carry(fingers.gestures.edgeSwiped(to: edge))
        }
      case .changed, .ended:
        carry(fingers.gestures.edgeSwipeMoved(cancelled: false))
      case .cancelled, .failed:
        carry(fingers.gestures.edgeSwipeMoved(cancelled: true))
      default:
        break
      }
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
        fingers.gestures.twoBegan(rightEdge: edges.isNotificationCenter(landing))
        carry(fingers.gestures.twoMoved(by: travel), pan)
      case .changed:
        carry(fingers.gestures.twoMoved(by: travel), pan)
      case .ended:
        carry(fingers.gestures.twoLifted(cancelled: false), pan)
      case .cancelled, .failed:
        carry(fingers.gestures.twoLifted(cancelled: true), pan)
      default:
        break
      }
    }

    // A pinch of two fingers that spread before they moved switches Fit and 100% about their middle.
    @objc private func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      switch pinch.state {
      case .began, .changed:
        guard fingers.gestures.pinched(pinch.scale), let scale = StageRules.scale(pinched: pinch.scale) else {
          return
        }
        switchScale(to: scale, about: pinch.location(in: self))
      case .ended, .cancelled, .failed:
        fingers.gestures.pinchEnded()
      default:
        break
      }
    }

    // Three fingers' tap: Look Up.
    @objc private func threeFingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended, fingers.gestures.taps(StageGesture.systemFingers) else {
        return
      }
      pane?.input.lookUp(at: tap.location(in: canvas), in: canvas.bounds.size)
    }

    // Three fingers' swipe: the desktops, Mission Control and the app's windows, by the fingers' travel in the window
    // since the third landed, so the picture's scale and scrolling don't change it.
    @objc private func threeFingersSwiped(_ pan: UIPanGestureRecognizer) {
      switch pan.state {
      case .began, .changed:
        carry(fingers.gestures.threeMoved())
      case .ended:
        carry(fingers.gestures.threeLifted(cancelled: false))
      case .cancelled, .failed:
        carry(fingers.gestures.threeLifted(cancelled: true))
      default:
        break
      }
    }

    // A finger landed, each counted: one that makes more fingers than were down ends what the fewer had under way.
    private func fingerCounted(at time: Duration) {
      carry(fingers.gestures.landed(at: time))
    }

    // The fingers' steps are carried out, a pan's with its speed and its fingers' middle. Steps that come with no
    // pan are another finger's taking over, which ends a scroll where it is, to coast nowhere.
    private func carry(_ steps: [FingerGestures.Step], _ pan: UIPanGestureRecognizer? = nil) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let velocity = pan?.velocity(in: self) ?? .zero
      let speed = hypot(velocity.x, velocity.y)
      for step in steps {
        switch step {
        case .pointerBegan(let travel):
          marks.endHoldRing()
          let time = Duration.seconds(CACurrentMediaTime())
          showCursor(at: input.pointerPanBegan(by: travel, speed: speed, in: size, time: time))
        case .pointerMoved(let travel):
          showCursor(at: input.pointerPanMoved(by: travel, speed: speed, in: size))
        case .pointerEnded:
          input.pointerPanEnded(in: size)
          followFinger(nil)
        case .edge(let edge):
          if let point = input.reachEdge(edge, in: size) {
            marks.endHoldRing()
            pane?.place(point, in: size)
            reveal(point)
          }
        case .two(let step):
          go(step, pan)
        case .swipeBegan:
          input.swipeBegan(.three)
        case .swipeMoved(let travel):
          input.swipeMoved(by: travel)
        case .swipeEnded:
          input.swipeEnded()
        case .holdEnded:
          endHold()
        case .pictureScrollEnded:
          endPictureScroll()
        }
      }
    }

    // Trackpad mode's pointer shows where a finger moved it, and the picture follows it at 100%.
    private func showCursor(at point: CGPoint) {
      marks.showPointer(at: point)
      followFinger(convert(point, from: canvas))
    }

    // A hold's drag ends: its button comes up where the Mac's pointer was last sent, and its ring and loupe go.
    private func endHold() {
      if let held = fingers.held {
        pane?.input.holdLifted(held, in: canvas.bounds.size)
      }
      fingers.held = nil
      fingers.track.ended()
      marks.endHoldRing()
      marks.loupe(fingers.loupe.lifted())
      followFinger(nil)
    }

    // Another finger joined one that pans the picture at 100% while the person controls the Mac: the picture's own
    // pan ends, as two fingers are the Mac's scroll.
    private func endPictureScroll() {
      let pan = scroller.panGestureRecognizer
      guard pane?.input.controlling == true, pan.isEnabled else {
        return
      }
      pan.isEnabled = false
      pan.isEnabled = true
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

    // Two fingers' step goes: Notification Center's swipe, or the Mac's scroll, in Touch mode with the pointer going to
    // their middle as it begins; a scroll its fingers lifted from after a flick coasts, and one another finger ended
    // doesn't.
    private func go(_ step: TwoFingerPan.Step, _ pan: UIPanGestureRecognizer?) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      switch step {
      case .swipeBegan:
        marks.endHoldRing()
        input.swipeBegan(.twoFromRightEdge)
      case .swipeMoved(let travel):
        input.swipeMoved(by: travel)
      case .swipeEnded:
        input.swipeEnded()
      case .scroll(let travel, let phase):
        let middle = pan?.location(in: canvas) ?? .zero
        input.touchScroll(travel, at: middle, picture: size, display: display, phase: phase)
        let now = Duration.seconds(CACurrentMediaTime())
        if phase == .ended, let pan,
          input.touchLift(pan.velocity(in: self), picture: size, display: display, at: now)
        {
          coaster.start(in: window?.windowScene)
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
