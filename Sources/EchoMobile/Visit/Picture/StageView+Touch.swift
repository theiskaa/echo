#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// Fingers on the picture: two fingers' tap, hold, scroll and pinch, three fingers' tap and swipe, and in Touch
    /// mode and while watching one finger's tap, in Touch mode its hold and drag, its slide and its swipe in from an
    /// edge.
    /// Each takes a finger's touches alone, so a trackpad's, a mouse's and the Pencil's never reach them, and a let go
    /// cuts short whichever is under way. A finger landing ends a coast, readies the taps the fingers' gestures give,
    /// and in Touch mode begins to fill the hold's ring. Every finger is watched from landing to lift
    /// (``FingerWatch``), and which gesture acts, and what it sends, is the fingers' count's to say
    /// (``FingerGestures``): the stage only tells it what its gestures see and carries out its steps. In Trackpad mode
    /// one finger's stroke is no gesture's: its own samples decide it (``OneFinger``). Nor is one finger's slide at Fit
    /// while watching: it is answered as the finger lifts.
    func addFingers() {
      gestures.know(picturePan: scroller.panGestureRecognizer)
      gestures.edge = { [weak self] in self?.edgePoint($0) }
      gestures.atSide = { [weak self] in self?.side($0) != nil }
      gestures.fromRightEdge = { [weak self] in self?.fromRightEdge($0) ?? false }
      gestures.landed = { [weak self] in self?.fingerLanded($0) }
      gestures.fingersCut = { [weak self] in self?.cutPad() }
      gestures.renewed = { [weak self] in self?.guardSwipeBack() }
      let watch = FingerWatch(target: nil, action: nil)
      watch.landed = { [weak self] in self?.fingerCounted(at: $0) }
      watch.sampled = { [weak self] in self?.padSampled($0, $1) }
      watch.ended = { [weak self] touch, sample, cancelled in
        self?.padEnded(touch, sample, cancelled: cancelled)
        if !cancelled {
          self?.watchedSlideEnded(at: sample.point)
        }
      }
      watch.travelled = { [weak self] in self?.fingers.gestures.travelled(by: $0, at: $1) }
      watch.paired = { [weak self] middle, spread, time in
        self?.fingersPaired(middle: middle, spread: spread, at: time)
      }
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
      let made: [(StageGesture, Selector)] = [
        (.tap, #selector(fingersTapped(_:))),
        (.doubleTap, #selector(doubleTapped(_:))),
        (.hold, #selector(fingersHeld(_:))),
        (.sideSwipe, #selector(sideSwiped(_:))),
        (.edgeSwipe, #selector(edgeSwiped(_:))),
        (.slide, #selector(slid(_:))),
        (.twoFingerTap, #selector(fingersTapped(_:))),
        (.twoFingerHold, #selector(fingersHeld(_:))),
        (.twoFingerScroll, #selector(twoFingersMoved(_:))),
        (.pinch, #selector(fingersPinched(_:))),
        (.threeFingerTap, #selector(threeFingersTapped(_:))),
        (.threeFingerSwipe, #selector(threeFingersSwiped(_:))),
      ]
      for (kind, action) in made {
        gestures.fingers(kind, on: self, action: action)
      }
    }

    // Two fingers alone are down: their samples decide whether they scroll or pinch, which a debug build measures.
    // Where they landed on the picture is read at their first, as a slight pinch before they scroll moves the picture.
    private func fingersPaired(middle: CGPoint, spread: CGFloat, at time: Duration) {
      let input = pane?.input
      let scrolls = GestureOrder.twoFingersScroll(input?.touchMode ?? .touch)
      let undecided = fingers.gestures.twoPinch == nil
      if fingers.gestures.pinchSince == nil {
        fingers.pairLanded = onPicture(middle) ? convert(middle, to: canvas) : nil
      }
      fingers.gestures.paired(middle: middle, spread: spread, at: time, scrolls: scrolls)
      input?.measure { $0.paired(apart: spread) }
      if undecided, let pinches = fingers.gestures.twoPinch {
        input?.decided(pinches ? .pinch : .scroll, at: time)
      }
    }

    /// The fingers' places are followed only while the room is a trackpad whose pad shows, as its lights show them;
    /// covered so no pad shows, or off the trackpad, nothing is worked out for them as they move, and the lights go
    /// at once. Asked again as control, the mode or the picture's place changes, and as a
    /// finger lands.
    func watchFingers() {
      let placing = pane?.input.padIsLive == true && pad != nil
      fingerWatch?.placing = placing
      if !placing {
        marks.pad.light([:], on: nil, dragging: false)
        marks.pad.hold(at: nil, on: nil, fading: nil)
      }
    }

    // A tap of one finger or two: two fingers' a right click, there in Touch mode and at the drawn pointer in Trackpad
    // mode, and one finger's, in Touch mode, a click there with a ring; while watching, the hint. Only the tap of as
    // many fingers as were down acts.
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

    // A finger lifted at `point`: while watching, one that slid over the picture at Fit, as if to scroll the Mac,
    // bounces Control as a tap does. One that panned or zoomed the picture doesn't, nor one in from the window's edge,
    // which brings in the list of Macs, nor one that scrolled the Mac until control stopped under it.
    private func watchedSlideEnded(at point: CGPoint) {
      guard !gestures.holdsOff, !scroller.isScrollEnabled, zooming.isIdle, let slide = fingers.gestures.loneSlide else {
        return
      }
      let landing = CGPoint(x: point.x - slide.x, y: point.y - slide.y)
      guard onPicture(landing), !StageRules.swipesBack(from: convert(landing, to: nil).x, moved: slide) else {
        return
      }
      fingers.slideAnswered = pane?.input.bounceControl() == true
    }

    /// One finger's tap, in Touch mode or while watching: a click there. Nothing while its stroke steps the Mac's
    /// switcher, or once its slide bounced Control, as UIKit reads a short slide as a tap too.
    ///
    /// - Parameters:
    ///   - stroke: The stroke it began.
    ///   - here: Where it was, on the stage.
    func tapped(as stroke: FingerStroke, at here: CGPoint) {
      guard stroke != .switcher, !fingers.slideAnswered else {
        return
      }
      click(Click.primary, at: convert(here, to: canvas), ring: here)
    }

    /// What one finger that landed at `point` of the stage does: while Switch Apps is held, it steps the Mac's
    /// switcher; in Trackpad mode as its spot in the room says, with the pad as it shows then, and otherwise the
    /// slide's scroll, which as a tap clicks.
    ///
    /// - Parameter point: Where it landed, on the stage.
    /// - Returns: What its stroke does.
    func stroke(landedAt point: CGPoint) -> FingerStroke {
      if pane?.input.keys.holdsSwitcher == true {
        return .switcher
      }
      guard pane?.input.padIsLive == true else {
        return .scroll
      }
      return FingerStroke(spot(of: point))
    }

    // Where a finger that landed at `point` of the stage is, in Trackpad mode: on the picture over a pad in an upright
    // roomy room, in the pad's corner, or on the trackpad. Beside the rail the picture is the pad, so no finger lands
    // on it over one.
    private func spot(of point: CGPoint) -> TrackpadSpot {
      TrackpadSpot.of(
        point,
        picture: besideRail ? .null : scroller.frame,
        places: fills ? nil : pad.map(padPlaces),
        room: pane?.room?.whole ?? .zero
      )
    }

    // The places on the pad as the person has them, on the stage, over a strip of typed text at its foot.
    func padPlaces(_ pad: CGRect) -> PadPlaces {
      PadPlaces(pad: pane?.room?.overStrip(pad) ?? pad, leftHanded: pane?.events.padPlaces().leftHanded == true)
    }

    // A finger on the picture over a pad in an upright roomy room puts Trackpad mode's pointer under it, felt once a
    // stroke.
    func place(at point: CGPoint) {
      let size = canvas.bounds.size
      guard let at = pane?.input.pointerPlaced(at: point, in: size) else {
        return
      }
      marks.showPointer(at: at)
      pane?.place(at, in: size)
    }

    // A double tap while watching zooms the picture to 100% about it, and from any zoom past Fit back to Fit; held and
    // dragged instead, it zooms with the finger.
    @objc private func doubleTapped(_ second: UILongPressGestureRecognizer) {
      oneFingerZoom(second.state, at: second.location(in: self))
    }

    // A click of a tap: where it landed in Touch mode, with a ring there where one is asked for, or at the drawn
    // pointer in Trackpad mode, where the tap is felt as a trackpad's click is.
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
      }
      pane?.place(place.point, in: size)
    }

    // A hold of one finger or two. One finger's is Touch mode's own (``TouchHold``), and presses nothing while it
    // steps the Mac's switcher. Two fingers' secondary button goes down at the wait's end, a drag follows them, and the
    // lift lets it up, as does another finger landing beside them.
    @objc private func fingersHeld(_ hold: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let here = hold.location(in: self)
      if gestures.kind(of: hold) == .hold {
        if fingers.landing.stroke != .switcher {
          touchHeld(hold.state, at: hold.numberOfTouches > .zero ? hold.location(ofTouch: .zero, in: self) : here)
        }
        return
      }
      let size = canvas.bounds.size
      let point = convert(here, to: canvas)
      let now = Duration.seconds(CACurrentMediaTime())
      switch hold.state {
      case .began:
        guard fingers.gestures.holdPressed(StageGesture.twoFingerHold.fingers ?? 2),
          let place = input.holdPressed(Click.secondary, at: point, in: size, time: now)
        else {
          return
        }
        fingers.held = Click.secondary
        fingers.track.began(at: here, time: now)
        // The hold drags now: its light takes the drag's tint though no finger moved.
        fingerWatch?.placeAgain()
        pane?.place(place.point, in: size)
        if case .pointer(let at) = place {
          marks.showPointer(at: at)
        } else {
          marks.showPointer(at: nil)
        }
      case .changed:
        guard fingers.held != nil else {
          return
        }
        let (travel, speed) = fingers.track.moved(to: here, at: now)
        switch input.holdMoved(to: point, as: fingerMove(travel, speed: speed, at: now), in: size) {
        case .finger:
          followFinger(here)
        case .pointer(let at):
          // A held button's travel goes the pointer's own way, so a zoomed view moves only as far as the pointer
          // pushes it, and never glides the Mac's point under a still finger.
          showPointer(at: at)
        }
      case .ended, .cancelled, .failed:
        fingers.gestures.holdLifted()
        endHold(byHand: hold.state == .ended)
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
        pane?.input.haptics.feel(.holdFull)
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
          fingers.track.began(at: at, time: now)
          holdMark.grabbed()
          marks.showLoupe(at: at)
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
        case .drop(let byHand):
          endHold(byHand: byHand)
        case .letGo:
          holdMark.fade()
        }
      }
    }

    // One finger's slide in Touch mode: the Mac scrolls under it, or while Switch Apps is held its switcher steps. What
    // it does was decided as it landed (``LandedStroke``).
    @objc private func slid(_ pan: UIPanGestureRecognizer) {
      let reading = PanReading(pan, in: self, travel: &fingers.slideTravel)
      let now = Duration.seconds(CACurrentMediaTime())
      switch pan.state {
      case .began, .changed:
        carry(fingers.gestures.slid(by: reading.travel, at: now), pan, reading)
      case .ended:
        carry(fingers.gestures.slideEnded(by: reading.travel, cancelled: false, at: now), pan, reading)
      case .cancelled, .failed:
        carry(fingers.gestures.slideEnded(by: .zero, cancelled: true, at: now), pan, reading)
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

    /// Two fingers: Notification Center's swipe when they landed at the right edge, else a scroll of the Mac once they
    /// move before they spread, coasting after a flick (``TwoFingerPan``).
    ///
    /// - Parameter pan: Their pan.
    @objc func twoFingersMoved(_ pan: UIPanGestureRecognizer) {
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

    // A pinch of two fingers that lean to a pinch zooms the picture, about their middle, or about Trackpad mode's
    // pointer, counted from where they landed; told no pinch after all, its zoom is given back, and a pinch told one
    // that a third finger joins holds where it is until it ends.
    @objc private func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      let controlling = pane?.input.controlling == true
      let givesBack = fingers.gestures.givesBackPinch(controlling: controlling)
      let ends = [.ended, .cancelled, .failed].contains(pinch.state)
      if fingers.gestures.pinchFollows(controlling: controlling, ends: ends) {
        zoom(pinch, about: pinch.location(in: self), since: fingers.gestures.pinchSince)
      } else if givesBack {
        giveBackZoom()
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

    // A finger landed, each counted: one that makes more fingers than were down ends what the fewer had under way, the
    // pad's stroke too, and the hold's ring goes.
    private func fingerCounted(at time: Duration) {
      fingers.slideAnswered = false
      carry(fingers.gestures.landed(at: time))
      if fingers.gestures.fingersDown > 1 {
        padJoined(at: time)
        holdMark.cancel()
      }
    }

    // The fingers' steps are carried out, a pan's with its speed, read with its translation whole, and one finger's
    // with where it is. Steps that come with no pan are another finger's taking over, which ends a scroll where it is,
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
      let time = Duration.seconds(CACurrentMediaTime())
      for step in steps {
        switch step {
        case .slideBegan(let travel):
          input.decided(.move, at: time)
          slid(by: travel, began: true, pan)
        case .slideMoved(let travel):
          slid(by: travel, began: false, pan)
        case .slideTapped:
          tapped(as: fingers.landing.stroke, at: pan?.location(in: self) ?? .zero)
        case .slideEnded:
          slideEnded(pan, velocity: reading?.velocity ?? .zero)
        case .edge(let edge):
          if let point = input.reachEdge(edge, in: size) {
            pane?.place(point, in: size)
            reveal(point)
          }
        case .two(let step):
          carryTwo(step, pan)
        case .swipeBegan:
          input.swipeBegan(.three)
        case .swipeMoved(let travel):
          input.swipeMoved(by: travel)
        case .swipeEnded:
          input.swipeEnded()
        case .holdEnded:
          endHold(byHand: false)
        case .pictureScrollEnded:
          endPictureScroll()
        }
      }
    }

    // Touch mode's slide moved: the Mac's scroll by its travel, or the Mac's switcher by its travel across.
    private func slid(by travel: CGPoint, began: Bool, _ pan: UIPanGestureRecognizer?) {
      guard let input = pane?.input else {
        return
      }
      guard fingers.landing.stroke != .switcher else {
        input.slideSwitcher(by: travel.x)
        return
      }
      if began {
        holdMark.cancel()
      }
      let at = pan?.location(in: canvas) ?? .zero
      let size = canvas.bounds.size
      input.touchScroll(travel, at: at, picture: size, display: display, phase: began ? .began : .changed)
    }

    // Touch mode's slide ended, by its lift or by another finger: the scroll ends, and coasts after a flick its finger
    // lifted from and not when another finger ended it; or the switcher's stroke ends.
    private func slideEnded(_ pan: UIPanGestureRecognizer?, velocity: CGPoint) {
      guard let input = pane?.input else {
        return
      }
      guard fingers.landing.stroke != .switcher else {
        input.switcherStrokeEnded()
        return
      }
      let size = canvas.bounds.size
      input.touchScroll(.zero, at: .zero, picture: size, display: display, phase: .ended)
      let now = Duration.seconds(CACurrentMediaTime())
      if pan != nil, input.touchLift(velocity, picture: size, display: display, at: now) {
        coaster.start(in: window?.windowScene)
      }
    }

    // Trackpad mode's pointer shows where a finger moved it, and a zoomed picture's view moves with it at a margin.
    func showPointer(at point: CGPoint) {
      marks.showPointer(at: point)
      if !push(toward: convert(point, from: canvas)) {
        followFinger(convert(point, from: canvas))
      }
    }

    // A hold ends: a drag's button comes up where the Mac's pointer was last sent, one finger's felt as a soft tap
    // where its lift made the drop, and its loupe and Touch mode's ring go.
    private func endHold(byHand: Bool) {
      if let held = fingers.held {
        pane?.input.holdLifted(held, in: canvas.bounds.size, felt: byHand)
      }
      fingers.held = nil
      fingers.touchHold = TouchHold()
      fingers.track.ended()
      marks.hideLoupe()
      holdMark.fade()
      followFinger(nil)
      pushEnded()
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
    // drags; off the pad, over the picture, on the map's buttons, in full screen or where no pad shows, none.
    private func light(_ fingers: [ObjectIdentifier: CGPoint]) {
      guard !fills, let input = pane?.input, input.padIsLive, let pad else {
        marks.pad.light([:], on: nil, dragging: false)
        return
      }
      let onPad = fingers.filter { pad.contains($0.value) && !mapButtons.reaches($0.value) }
      marks.pad.light(onPad, on: pad, dragging: self.fingers.held != nil)
    }

    // The pad as the room under the picture draws it, on the stage: under the picture at Fit, and where a zoom past
    // Fit keeps it; beside the rail, and in Trackpad mode held sideways with no deck (``PicturePad``), what shows of
    // the picture itself; nil where none shows.
    var pad: CGRect? {
      guard let picture = pictureFrame else {
        return nil
      }
      if besideRail {
        return scroller.frame.intersection(bounds)
      }
      if let pane, let zoomed = pane.zoomed, let split = pane.padSplit(at: zoomed) {
        return split.pad
      }
      let deck = DeckRule.frame(
        in: bounds.size,
        picture: picture,
        cover: pane?.room?.cover,
        halves: pane?.room?.halves
      )
      guard pane?.input.roomIsTrackpad == true, PicturePad.holds(room: bounds.size, deck: deck) else {
        return deck
      }
      return scroller.frame.intersection(bounds)
    }

    // Whether the picture stands beside the rail, where it is Trackpad mode's pad and the page's bar is hidden.
    var besideRail: Bool {
      pane?.room?.rail != nil
    }

    /// Whether the picture fills the room, as in full screen, where nothing of Echo's stands on it.
    var fills: Bool {
      pane?.room?.fills == true
    }

    // Every finger lifted: the next finger decides its stroke afresh, and a ring no hold took goes.
    private func allLifted() {
      pane?.input.fingersLifted(at: .seconds(CACurrentMediaTime()))
      pane?.input.haptics.ended(.stage)
      fingers.landing.lifted()
      sideFingersLifted()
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
      pane?.input.haptics.ready([.grab, .click, .secondaryClick, .drop])
      guard let input = pane?.input else {
        return
      }
      let here = touch.location(in: self)
      let first = fingerWatch?.isEmpty != false
      fingers.landing.landed(stroke(landedAt: here))
      input.fingerLanded(at: .seconds(touch.timestamp), stroke: fingers.landing.stroke, first: first)
      if first {
        pointerStands()
        padLanded(touch, stroke: fingers.landing.stroke)
      }
      if input.controlling, input.touchMode == .touch, onPicture(here), fingers.landing.stroke != .switcher {
        holdMark.filling(at: here, over: StageGesture.touchHoldTime)
      }
      macTouched(at: here)
    }

    // Whether two fingers' pan landed in Notification Center's band at the picture's right edge and moves in from it,
    // as it would begin.
    private func fromRightEdge(_ pan: UIPanGestureRecognizer) -> Bool {
      let location = pan.location(in: self)
      let travel = pan.translation(in: self)
      let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
      return edges.isNotificationCenter(landing, moving: travel)
    }

    // Two fingers' step goes: Notification Center's swipe, or the Mac's scroll. On the picture a scroll begins where
    // they landed, not where they had moved to by the time it was told, and the drawn pointer shows there. One its
    // fingers lifted from after a flick coasts, at the speed of their own last samples. One a third finger ended
    // doesn't, nor one that moved the pointer and was likely a tap that slipped, and the pointer goes back. On the
    // trackpad the same stroke scrolls the Mac as far at Fit as zoomed.
    private func carryTwo(_ step: TwoFingerPan.Step, _ pan: UIPanGestureRecognizer?) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let reach = input.touchMode == .trackpad ? fitSize : size
      switch step {
      case .swipeBegan:
        input.swipeBegan(.twoFromRightEdge)
      case .swipeMoved(let travel):
        input.swipeMoved(by: travel)
      case .swipeEnded:
        input.swipeEnded()
      case .scroll(let travel, let phase):
        if phase == .began {
          input.scrollBegan(by: travel)
        }
        let landed = fingers.pairLanded
        input.touchScroll(travel, at: landed, picture: size, reach: reach, display: display, phase: phase)
        if phase == .began, input.controlling, input.touchMode == .trackpad, !input.pointer.holds {
          marks.showPointer(at: input.pointerPoint(in: size))
        }
        guard phase == .ended else {
          return
        }
        let now = Duration.seconds(CACurrentMediaTime())
        if pan == nil || fingers.gestures.twoSlipped, let back = input.scrollUnmeant(in: size) {
          marks.showPointer(at: back)
        } else if pan != nil, input.touchLift(fingers.gestures.twoSpeed(), picture: reach, display: display, at: now) {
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
    var display: CGSize {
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
        tracking: pane?.events.trackingSpeed() ?? .standard
      )
    }

    /// At 100% the picture scrolls to the edge a swipe reached, so what the Mac shows there is in sight; it is there at
    /// once with Reduce Motion.
    ///
    /// - Parameter point: Where the swipe reached the display's edge, on the picture.
    func reveal(_ point: CGPoint) {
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
      let target = layout.offset(wanted, room: uncovered.size)
      guard !marks.reduceMotion else {
        scroll(to: target, by: .hand)
        rests(at: target)
        return
      }
      scroller.setContentOffset(target, animated: true)
    }
  }
#endif
