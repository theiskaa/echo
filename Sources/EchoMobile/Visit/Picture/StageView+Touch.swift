#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// Fingers on the picture: a tap, a hold and its drag, two fingers' tap, hold, scroll and pinch, three fingers' tap
    /// and swipe, a swipe in from an edge and one finger's slide in Touch mode, and one finger moving the drawn pointer
    /// in Trackpad mode. Each takes a finger's touches alone, so a trackpad's, a mouse's and the Pencil's never reach
    /// them, and a let go cuts short whichever is under way. A finger landing ends a coast, readies the taps the
    /// fingers' gestures give, and in Touch mode begins to fill the hold's ring; one finger's hold begins only where
    /// its stroke may press (``LandedStroke``). Every
    /// finger is watched from landing to lift (``FingerWatch``), and which gesture acts, and what it sends, is the
    /// fingers' count's to say (``FingerGestures``): the stage only tells it what its gestures see and carries out its
    /// steps.
    func addFingers() {
      let made: [(StageGesture, Selector)] = [
        (.tap, #selector(fingersTapped(_:))),
        (.doubleTap, #selector(doubleTapped(_:))),
        (.hold, #selector(fingersHeld(_:))),
        (.edgeSwipe, #selector(edgeSwiped(_:))),
        (.pointerMove, #selector(pointerPanned(_:))),
        (.slide, #selector(pointerPanned(_:))),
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
      gestures.fromRightEdge = { [weak self] in self?.fromRightEdge($0) ?? false }
      gestures.landed = { [weak self] in self?.fingerLanded($0) }
      gestures.holds = { [weak self] in
        guard let self else {
          return true
        }
        return fingers.landing.holds(trackpad: pane?.input.roomIsTrackpad == true)
      }
      let watch = FingerWatch(target: nil, action: nil)
      watch.landed = { [weak self] in self?.fingerCounted(at: $0) }
      watch.travelled = { [weak self] in self?.fingers.gestures.travelled(by: $0, at: $1) }
      watch.lifted = { [weak self, weak watch] time in
        self?.fingers.gestures.lifted(at: time)
        if watch?.isEmpty == true {
          self?.gestures.fingersLifted()
          self?.allLifted()
        }
      }
      watch.placed = { [weak self] in self?.light($0) }
      gestures.watch(watch, on: self)
      fingerWatch = watch
    }

    /// The fingers' places are followed only while the room is a trackpad whose pad shows, as its lights show them;
    /// held sideways or covered so no pad shows, or off the trackpad, nothing is worked out for them as they
    /// move, and the lights go at once. Asked again as control, the mode or the picture's place changes, and as a
    /// finger lands.
    func watchFingers() {
      let placing = pane?.input.roomIsTrackpad == true && pad != nil
      fingerWatch?.placing = placing
      if !placing {
        marks.pad.light([:], on: nil, dragging: false)
      }
    }

    // A tap of one finger or two: a click there in Touch mode, with a ring where one finger's landed, or at the drawn
    // pointer in Trackpad mode, one finger's a right click in the pad's corner, and on the picture over a pad only
    // placing the pointer; while watching, the hint. Only the tap of as many fingers as were down acts.
    @objc private func fingersTapped(_ tap: UITapGestureRecognizer) {
      let kind = gestures.kind(of: tap)
      guard tap.state == .ended, fingers.gestures.taps(kind.fingers ?? 1) else {
        return
      }
      holdMark.cancel()
      let here = tap.location(in: self)
      guard kind == .tap else {
        click(Click.secondary, at: tap.location(in: canvas), ring: nil)
        return
      }
      tapped(as: fingers.landing.stroke, at: here)
    }

    // One finger's tap, as the stroke it began says: a click, a right click in the pad's corner, or the pointer placed
    // on the picture.
    private func tapped(as stroke: FingerStroke, at here: CGPoint) {
      let point = convert(here, to: canvas)
      switch stroke {
      case .place:
        place(at: point)
      case .pointer(let button) where button != Click.primary:
        click(button, at: point, ring: nil)
        if let pad, pane?.input.controlling == true {
          marks.pad.cornerTapped(at: here, places: padPlaces(pad), pad: pad)
        }
        pane?.usedPlace(.corner)
      case .pointer, .scroll:
        click(Click.primary, at: point, ring: here)
      }
    }

    // What one finger that landed at `point` of the stage does: in Trackpad mode as its spot in the room says, with
    // the pad as it shows then, and otherwise the slide's scroll, which as a tap clicks.
    private func stroke(landedAt point: CGPoint) -> FingerStroke {
      guard pane?.input.roomIsTrackpad == true else {
        return .scroll
      }
      return FingerStroke(spot(of: point))
    }

    // Where a finger that landed at `point` of the stage is, in Trackpad mode: on the picture over a pad, in the pad's
    // corner or strip, or on the trackpad. Beside the rail the picture is the pad, so no finger lands on it over one.
    private func spot(of point: CGPoint) -> TrackpadSpot {
      TrackpadSpot.of(point, picture: besideRail ? .null : scroller.frame, places: pad.map(padPlaces))
    }

    // The places on the pad as the person has them, on the stage.
    private func padPlaces(_ pad: CGRect) -> PadPlaces {
      PadPlaces(pad: pad, leftHanded: pane?.padPlaces().leftHanded == true)
    }

    // A finger on the picture over a pad puts Trackpad mode's pointer under it, with a soft tap as it does once a
    // stroke.
    private func place(at point: CGPoint, felt: Bool = true) {
      let size = canvas.bounds.size
      guard let at = pane?.input.pointerPlaced(at: point, in: size) else {
        return
      }
      marks.showPointer(at: at)
      pane?.place(at, in: size)
      if felt, pane?.haptics() == true {
        dropFeel.impactOccurred(at: convert(at, from: canvas))
      }
    }

    // A double tap while watching zooms the picture to 100% about it, and from any zoom past Fit back to Fit; held and
    // dragged instead, it zooms with the finger.
    @objc private func doubleTapped(_ second: UILongPressGestureRecognizer) {
      oneFingerZoom(second.state, at: second.location(in: self))
    }

    // A click of a tap: where it landed in Touch mode, with a ring there where one is asked for, or at the drawn
    // pointer in Trackpad mode, where the pad dips and the tap is felt as a trackpad's click is.
    private func click(_ button: UInt8, at point: CGPoint, ring: CGPoint?) {
      let size = canvas.bounds.size
      let time = Duration.seconds(CACurrentMediaTime())
      guard let place = pane?.input.tap(button, at: point, in: size, time: time) else {
        return
      }
      switch place {
      case .finger:
        if let ring {
          marks.ring(at: ring)
        }
      case .pointer(let point):
        marks.showPointer(at: point)
        pane?.padPressed()
        if pane?.haptics() == true {
          tapFeel.impactOccurred(intensity: TouchLayout.tapFeel, at: convert(point, from: canvas))
        }
      }
      pane?.place(place.point, in: size)
    }

    // A hold of one finger or two: its button goes down at the wait's end, one finger's with a firm tap felt, a drag
    // follows the finger, with the loupe over one finger's where it is, and the lift lets it up, as does another
    // finger landing beside it. In Touch mode one finger's hold is Touch mode's own (``TouchHold``), and in Trackpad
    // mode one on the picture over a pad only places the pointer, and moves it with the finger.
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
      if one, input.touchMode == .touch {
        touchHeld(hold.state, at: here)
        return
      }
      if one, fingers.landing.stroke == .place {
        placeHeld(hold.state, at: point)
        return
      }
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
        // The hold drags now: its light takes the drag's tint though no finger moved.
        fingerWatch?.placeAgain()
        if one, pane?.haptics() == true {
          pressFeel.impactOccurred(at: here)
        }
        fingers.drops = one
        pane?.place(place.point, in: size)
        if case .pointer(let at) = place {
          marks.showPointer(at: at)
        } else {
          marks.showPointer(at: nil)
          if one {
            marks.showLoupe(at: here)
          }
        }
      case .changed:
        guard fingers.held != nil else {
          return
        }
        let (travel, speed) = fingers.track.moved(to: here, at: now)
        marks.moveLoupe(to: here)
        let finger = fingerMove(travel, speed: speed, at: now)
        switch input.holdMoved(to: point, as: finger, in: size) {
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

    // Touch mode's hold of one finger: at the wait's end its ring is full, with a light tap felt and a word saying a
    // lift right-clicks; a move past the slack grabs where it rested, with a firm tap and the loupe, and drags; the
    // lift right-clicks or drops.
    private func touchHeld(_ state: UIGestureRecognizer.State, at here: CGPoint) {
      switch state {
      case .began:
        guard fingers.gestures.holdPressed(1), pane?.input.controlling == true else {
          holdMark.cancel()
          return
        }
        fingers.touchHold.held(at: here)
        holdMark.move(to: here)
        holdMark.full(MobileWords.holdRightClick)
        if pane?.haptics() == true {
          tapFeel.impactOccurred(at: here)
        }
      case .changed:
        carryHold(fingers.touchHold.moved(to: here, slack: StageGesture.holdSlack))
      case .ended:
        fingers.gestures.holdLifted()
        carryHold(fingers.touchHold.lifted())
      case .cancelled, .failed:
        fingers.gestures.holdLifted()
        carryHold(fingers.touchHold.ended())
      default:
        break
      }
    }

    // Touch mode's hold's steps are carried out.
    private func carryHold(_ steps: [TouchHold.Step]) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let now = Duration.seconds(CACurrentMediaTime())
      for step in steps {
        switch step {
        case .rightClick(let at):
          holdMark.fade()
          click(Click.secondary, at: convert(at, to: canvas), ring: nil)
        case .grab(let at):
          guard let place = input.holdPressed(Click.primary, at: convert(at, to: canvas), in: size, time: now) else {
            holdMark.fade()
            continue
          }
          fingers.held = Click.primary
          fingers.drops = true
          fingers.track.began(at: at, time: now)
          holdMark.grabbed()
          marks.showLoupe(at: at)
          if pane?.haptics() == true {
            pressFeel.impactOccurred(at: at)
          }
          pane?.place(place.point, in: size)
        case .drag(let at):
          guard fingers.held != nil else {
            continue
          }
          let (travel, speed) = fingers.track.moved(to: at, at: now)
          holdMark.move(to: at)
          marks.moveLoupe(to: at)
          input.holdMoved(to: convert(at, to: canvas), as: fingerMove(travel, speed: speed, at: now), in: size)
          followFinger(at)
        case .drop:
          endHold()
        }
      }
    }

    // Trackpad mode's hold of one finger on the picture over a pad: the pointer goes under it, felt once, and follows
    // it; nothing presses.
    private func placeHeld(_ state: UIGestureRecognizer.State, at point: CGPoint) {
      switch state {
      case .began:
        place(at: point)
      case .changed:
        place(at: point, felt: false)
      default:
        break
      }
    }

    // One finger's stroke: in Trackpad mode it moves the drawn pointer, farther when fast, its button up whatever came
    // before it; from the pad's strip it scrolls, and on the picture over a pad it places the pointer under it. In
    // Touch mode it is the slide, which scrolls the Mac under it. What it does was decided as it landed
    // (``LandedStroke``).
    @objc private func pointerPanned(_ pan: UIPanGestureRecognizer) {
      let reading = PanReading(pan, in: self, travel: &fingers.pointerTravel)
      switch pan.state {
      case .began, .changed:
        carry(fingers.gestures.pointerPanned(by: reading.travel, at: .seconds(CACurrentMediaTime())), pan, reading)
      case .ended:
        carry(fingers.gestures.pointerPanEnded(cancelled: false, at: .seconds(CACurrentMediaTime())), pan, reading)
      case .cancelled, .failed:
        carry(fingers.gestures.pointerPanEnded(cancelled: true, at: .seconds(CACurrentMediaTime())), pan, reading)
      default:
        break
      }
    }

    // A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    // place the picture keeps clear of a keyboard; at 100% the picture scrolls to it.
    @objc private func edgeSwiped(_ pan: UIPanGestureRecognizer) {
      switch pan.state {
      case .began:
        holdMark.cancel()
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
      let reading = PanReading(pan, in: self, travel: &fingers.twoTravel)
      let travel = reading.travel
      switch pan.state {
      case .began:
        let location = pan.location(in: self)
        let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
        fingers.gestures.twoBegan(rightEdge: edges.isNotificationCenter(landing, moving: travel))
        carry(fingers.gestures.twoMoved(by: travel), pan, reading)
      case .changed:
        carry(fingers.gestures.twoMoved(by: travel), pan, reading)
      case .ended:
        carry(fingers.gestures.twoLifted(cancelled: false), pan, reading)
      case .cancelled, .failed:
        carry(fingers.gestures.twoLifted(cancelled: true), pan, reading)
      default:
        break
      }
    }

    // A pinch of two fingers that spread before they moved zooms the picture, about their middle, or about Trackpad
    // mode's pointer, from the moment it is told a pinch.
    @objc private func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      switch pinch.state {
      case .began, .changed:
        if fingers.gestures.pinched(pinch.scale, controlling: pane?.input.controlling == true) {
          zoom(pinch, about: pinch.location(in: self))
        }
      case .ended, .cancelled, .failed:
        fingers.gestures.pinchEnded()
        zoom(pinch, about: pinch.location(in: self))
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

    // A finger landed, each counted: one that makes more fingers than were down ends what the fewer had under way, and
    // the hold's ring goes.
    private func fingerCounted(at time: Duration) {
      carry(fingers.gestures.landed(at: time))
      if fingers.gestures.fingersDown > 1 {
        holdMark.cancel()
      }
    }

    // The fingers' steps are carried out, a pan's with its speed, read with its translation whole, and its fingers'
    // middle. Steps that come with no pan are another finger's taking over, which ends a scroll where it is,
    // to coast nowhere.
    private func carry(
      _ steps: [FingerGestures.Step],
      _ pan: UIPanGestureRecognizer? = nil,
      _ reading: PanReading? = nil
    ) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let speed = reading?.speed ?? .zero
      let time = Duration.seconds(CACurrentMediaTime())
      for step in steps {
        switch step {
        case .pointerBegan(let travel):
          stroked(by: travel, began: true, pan, speed: speed, at: time)
        case .pointerMoved(let travel):
          stroked(by: travel, began: false, pan, speed: speed, at: time)
        case .pointerTapped:
          tapped(as: fingers.landing.stroke, at: pan?.location(in: self) ?? .zero)
        case .pointerEnded:
          strokeEnded(pan, velocity: reading?.velocity ?? .zero)
        case .edge(let edge):
          if let point = input.reachEdge(edge, in: size) {
            pane?.place(point, in: size)
            reveal(point)
          }
        case .two(let step):
          carryTwo(step, pan, velocity: reading?.velocity ?? .zero)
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

    // One finger's stroke moved, as it does: Trackpad mode's pointer by its travel, the Mac's scroll by it, or the
    // pointer under the finger on the picture, felt as it begins.
    private func stroked(
      by travel: CGPoint,
      began: Bool,
      _ pan: UIPanGestureRecognizer?,
      speed: CGFloat,
      at time: Duration
    ) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      switch fingers.landing.stroke {
      case .pointer:
        let finger = fingerMove(travel, speed: speed, at: time)
        showPointer(at: input.pointerMoved(finger, in: size))
      case .scroll:
        if began {
          holdMark.cancel()
        }
        if input.roomIsTrackpad, let pad, let finger = pan?.location(in: self) {
          marks.pad.scrolls(at: finger, places: padPlaces(pad), pad: pad)
        }
        let at = pan?.location(in: canvas) ?? .zero
        input.touchScroll(travel, at: at, picture: size, display: display, phase: began ? .began : .changed)
      case .place:
        place(at: pan?.location(in: canvas) ?? .zero, felt: began)
      }
    }

    // One finger's stroke ended, by its lift or by another finger: the pointer's move ends, or the scroll, which coasts
    // after a flick its finger lifted from and not when another finger ended it. A scroll from the pad's strip has
    // been used.
    private func strokeEnded(_ pan: UIPanGestureRecognizer?, velocity: CGPoint) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      switch fingers.landing.stroke {
      case .pointer:
        followFinger(nil)
        pushEnded()
      case .scroll:
        input.touchScroll(.zero, at: .zero, picture: size, display: display, phase: .ended)
        let now = Duration.seconds(CACurrentMediaTime())
        if pan != nil, input.touchLift(velocity, picture: size, display: display, at: now) {
          coaster.start(in: window?.windowScene)
        }
        if input.roomIsTrackpad {
          if let pad {
            marks.pad.scrolls(at: nil, places: padPlaces(pad), pad: pad)
          }
          pane?.usedPlace(.strip)
        }
      case .place:
        followFinger(nil)
      }
    }

    // Trackpad mode's pointer shows where a finger moved it, and a zoomed picture's view moves with it at a margin.
    private func showPointer(at point: CGPoint) {
      marks.showPointer(at: point)
      if !push(toward: convert(point, from: canvas)) {
        followFinger(convert(point, from: canvas))
      }
    }

    // A hold ends: a drag's button comes up where the Mac's pointer was last sent, one finger's felt as a soft tap,
    // and its loupe and Touch mode's ring go.
    private func endHold() {
      if let held = fingers.held {
        pane?.input.holdLifted(held, in: canvas.bounds.size)
        if fingers.drops, pane?.haptics() == true {
          dropFeel.impactOccurred(at: fingers.track.last ?? center)
        }
      }
      fingers.held = nil
      fingers.drops = false
      fingers.touchHold = TouchHold()
      fingers.track.ended()
      marks.hideLoupe()
      holdMark.fade()
      followFinger(nil)
    }

    // A third finger joined two that pan the picture at 100% while the person controls the Mac: the picture's own pan
    // ends, as three fingers are the Mac's swipes.
    private func endPictureScroll() {
      if pane?.input.controlling == true {
        cancelPicturePan()
      }
    }

    /// The picture's own pan ends where it is, and stays on for the next finger.
    func cancelPicturePan() {
      let pan = scroller.panGestureRecognizer
      if pan.isEnabled {
        pan.isEnabled = false
        pan.isEnabled = true
      }
    }

    // Each finger on the pad shows a soft press and a short trail as it moves, the press in the accent while a hold
    // drags; off the pad, over the picture or where no pad shows, none.
    private func light(_ fingers: [ObjectIdentifier: CGPoint]) {
      guard let input = pane?.input, input.roomIsTrackpad, let pad else {
        marks.pad.light([:], on: nil, dragging: false)
        return
      }
      marks.pad.light(fingers.filter { pad.contains($0.value) }, on: pad, dragging: self.fingers.held != nil)
    }

    // The pad as the room under the picture draws it, on the stage: under the picture at Fit, and where a zoom past
    // Fit keeps it; beside the rail, what shows of the picture itself; nil where none shows.
    private var pad: CGRect? {
      guard let picture = pictureFrame else {
        return nil
      }
      if besideRail {
        return scroller.frame.intersection(bounds)
      }
      if let pane, let zoomed = pane.zoomed, let split = pane.padSplit(at: zoomed) {
        return split.pad
      }
      return DeckRule.frame(in: bounds.size, picture: picture, cover: pane?.room?.cover)
    }

    // Whether the picture stands beside the rail, where it is Trackpad mode's pad.
    private var besideRail: Bool {
      pane?.room?.rail != nil
    }

    // Every finger lifted: the next finger decides its stroke afresh, and a ring no hold took goes.
    private func allLifted() {
      fingers.landing.lifted()
      if fingers.touchHold.state == .idle {
        holdMark.cancel()
      }
    }

    // A finger landed, once for each touch: a zoom settling stops where it is, a coast ends, the fingers' taps are
    // readied, the first decides what its stroke does with the room as it stands, and on the picture in Touch mode the
    // hold's ring begins to fill.
    private func fingerLanded(_ touch: UITouch) {
      // The pad is asked for as the finger lands, as the stage may have been laid out since it last was.
      watchFingers()
      catchZoom()
      followCut()
      pressFeel.prepare()
      tapFeel.prepare()
      dropFeel.prepare()
      guard let input = pane?.input else {
        return
      }
      input.fingerLanded(at: .seconds(touch.timestamp))
      let here = touch.location(in: self)
      fingers.landing.landed(stroke(landedAt: here))
      if input.controlling, input.touchMode == .touch, onPicture(here) {
        holdMark.filling(at: here, over: StageGesture.touchHoldTime)
      }
    }

    // Whether two fingers' pan landed in Notification Center's band at the picture's right edge and moves in from it,
    // as it would begin.
    private func fromRightEdge(_ pan: UIPanGestureRecognizer) -> Bool {
      let location = pan.location(in: self)
      let travel = pan.translation(in: self)
      let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
      return edges.isNotificationCenter(landing, moving: travel)
    }

    // Two fingers' step goes: Notification Center's swipe, or the Mac's scroll, in Touch mode with the pointer going to
    // their middle as it begins; a scroll its fingers lifted from after a flick coasts, and one another finger ended
    // doesn't.
    private func carryTwo(_ step: TwoFingerPan.Step, _ pan: UIPanGestureRecognizer?, velocity: CGPoint) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      switch step {
      case .swipeBegan:
        input.swipeBegan(.twoFromRightEdge)
      case .swipeMoved(let travel):
        input.swipeMoved(by: travel)
      case .swipeEnded:
        input.swipeEnded()
      case .scroll(let travel, let phase):
        let middle = pan?.location(in: canvas) ?? .zero
        input.touchScroll(travel, at: middle, picture: size, display: display, phase: phase)
        let now = Duration.seconds(CACurrentMediaTime())
        if phase == .ended, pan != nil, input.touchLift(velocity, picture: size, display: display, at: now) {
          coaster.start(in: window?.windowScene)
        }
      }
    }

    // The edges of the part of the picture nothing covers, on the stage.
    private var edges: EdgeReach {
      EdgeReach(picture: convert(canvas.bounds, from: canvas), shown: uncovered, zoomed: layout?.fits == false)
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

    // A finger's step on the stage, in the stage's room, at the tracking speed the person set.
    private func fingerMove(_ travel: CGPoint, speed: CGFloat, at time: Duration) -> FingerMove {
      FingerMove(
        travel: travel,
        speed: speed,
        time: time,
        display: display,
        room: pad?.width ?? bounds.width,
        tracking: pane?.trackingSpeed() ?? .standard
      )
    }

    // At 100% the picture scrolls to the edge a swipe reached, so what the Mac shows there is in sight.
    private func reveal(_ point: CGPoint) {
      guard let layout, !layout.fits else {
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
