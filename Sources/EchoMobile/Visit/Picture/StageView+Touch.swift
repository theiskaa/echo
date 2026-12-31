#if os(iOS)
  import EchoUI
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
      gestures.beside = { [weak self] in self?.onPicture($0) == false }
      gestures.aside = { [weak self] touch in
        guard let self else {
          return false
        }
        let point = touch.location(in: self)
        return hint.reaches(point) || map.reaches(point) || mapButtons.reaches(point)
      }
      gestures.landedAside = { [weak self] in self?.pane?.input.controlTouched() }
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
  }
#endif
