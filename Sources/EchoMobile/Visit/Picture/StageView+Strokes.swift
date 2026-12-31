#if os(iOS)
  import EchoUI
  import UIKit

  /// Fingers' slides, scrolls and swipes, whose steps the fingers' count says (``FingerGestures``).
  extension StageView {
    /// Two fingers alone are down: their samples decide whether they scroll or pinch, which a debug build measures.
    /// Where they landed on the picture is read at their first, as a slight pinch before they scroll moves the picture.
    func fingersPaired(middle: CGPoint, spread: CGFloat, at time: Duration) {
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

    /// One finger's slide in Touch mode: the Mac scrolls under it, or while Switch Apps is held its switcher steps.
    /// What it does was decided as it landed (``LandedStroke``).
    @objc func slid(_ pan: UIPanGestureRecognizer) {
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

    /// A swipe in from an edge in Touch mode: the Mac's pointer goes to that edge of its display, which becomes the
    /// place the picture keeps clear of a keyboard; at 100% the picture scrolls to it.
    @objc func edgeSwiped(_ pan: UIPanGestureRecognizer) {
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

    /// A pinch of two fingers that lean to a pinch zooms the picture, about their middle, or about Trackpad mode's
    /// pointer, counted from where they landed; told no pinch after all, its zoom is given back, and a pinch told one
    /// that a third finger joins holds where it is until it ends.
    @objc func fingersPinched(_ pinch: UIPinchGestureRecognizer) {
      let controlling = pane?.input.controlling == true
      let givesBack = fingers.gestures.givesBackPinch(controlling: controlling)
      let ends = [.ended, .cancelled, .failed].contains(pinch.state)
      if fingers.gestures.pinchFollows(controlling: controlling, ends: ends) {
        zoom(pinch, about: pinch.location(in: self), since: fingers.gestures.pinchSince)
      } else if givesBack {
        giveBackZoom()
      }
    }

    /// Three fingers' swipe: the desktops, Mission Control and the app's windows, by the fingers' travel in the window
    /// since the third landed, so the picture's scale and scrolling don't change it.
    @objc func threeFingersSwiped(_ pan: UIPanGestureRecognizer) {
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

    /// The fingers' steps are carried out, a pan's with its speed, read with its translation whole, and one finger's
    /// with where it is. Steps that come with no pan are another finger's taking over, which ends a scroll where it is,
    /// to coast nowhere.
    func carry(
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

    /// Whether two fingers' pan landed in Notification Center's band at the picture's right edge and moves in from it,
    /// as it would begin.
    func fromRightEdge(_ pan: UIPanGestureRecognizer) -> Bool {
      let location = pan.location(in: self)
      let travel = pan.translation(in: self)
      let landing = CGPoint(x: location.x - travel.x, y: location.y - travel.y)
      return edges.isNotificationCenter(landing, moving: travel)
    }

    // The edges of the part of the picture nothing covers, on the stage.
    private var edges: EdgeReach {
      EdgeReach(picture: convert(canvas.bounds, from: canvas), shown: uncovered, zoomed: layout?.fits == false)
    }

    /// Where the Mac's pointer goes for a swipe in from an edge, as its pan begins: nil for one that didn't land in a
    /// band, or moves along or out of it.
    func edgePoint(_ pan: UIPanGestureRecognizer) -> CGPoint? {
      let travel = pan.translation(in: self)
      let location = pan.location(in: self)
      return edges.reach(from: CGPoint(x: location.x - travel.x, y: location.y - travel.y), moving: travel)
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
