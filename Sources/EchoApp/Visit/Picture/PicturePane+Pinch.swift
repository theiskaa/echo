import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// Zooms in or out a step of about a quarter, stopping on Fit and 100%, about the middle of what shows, on the settle
  /// spring, as the View menu or its keys ask. A pinch under way keeps the zoom.
  ///
  /// - Parameter zoomingIn: Whether in.
  func step(in zoomingIn: Bool) {
    guard let fit = fitValue, let value = aimedValue else {
      return
    }
    let target = StageZoom.quarterStep(from: value, fit: fit, in: zoomingIn)
    zoom(to: target, about: nil)
  }

  /// Zooms to `target` on the settle spring, about `point` of what shows, its middle for none. A settle under way
  /// goes on there from where it shows at the speed it has; a pinch under way keeps the zoom.
  ///
  /// - Parameters:
  ///   - target: The zoom.
  ///   - point: What stays where it is, from the top left of what shows; nil for its middle.
  func zoom(to target: StageZoom, about point: CGPoint?) {
    if case .following = zooms.phase {
      return
    }
    guard let fit = fitValue, aimedValue != target.value(fit: fit) || zooms.zoom != target else {
      return
    }
    let room = zoomRoom
    let speed = zooms.phase.speed(at: CACurrentMediaTime())
    let pinch = pinch(about: point ?? CGPoint(x: room.width / 2, y: room.height / 2))
    caretScroll.stop()
    typing.handMoved()
    settle(pinch, to: target, speed: speed, by: .hand)
  }

  // A zoom from what shows now, holding the point of the picture under `point` of what shows.
  private func pinch(about point: CGPoint) -> StagePinch {
    let value = shownValue ?? 1
    let offset = scrolledTo
    let size = picture.frame.size
    let anchor = CGPoint(
      x: size.width > 0 ? (point.x + offset.x) / size.width : PaneZooming.centre.x,
      y: size.height > 0 ? (point.y + offset.y) / size.height : PaneZooming.centre.y
    )
    return StagePinch(anchor: anchor, from: value, laidOut: value, shown: value, at: point)
  }

  // Where an event is, from the top left of what shows.
  private func roomPoint(of event: NSEvent) -> CGPoint {
    let clip = scroller.contentView
    let point = clip.convert(event.locationInWindow, from: nil)
    return CGPoint(x: point.x - clip.bounds.minX, y: clip.bounds.maxY - point.y)
  }

  /// A step of a pinch on the trackpad: it zooms about the pointer, which stays still, the picture following the
  /// fingers counted from their landing and giving a little past either end; let go, it is carried on by its speed
  /// onto where it comes to rest (``StageZoom/landing(_:speed:fit:)``) and settles there.
  ///
  /// - Parameter event: The pinch's step.
  func pinched(_ event: NSEvent) {
    guard let fit = fitValue else {
      return
    }
    switch event.phase {
    case .began:
      beginPinch(event)
    case .changed:
      if zooms.pinch == nil {
        beginPinch(event)
      }
      movePinch(event, fit: fit)
    case .ended, .cancelled:
      endPinch(event, fit: fit)
    default:
      break
    }
  }

  private func beginPinch(_ event: NSEvent) {
    settleLink?.invalidate()
    settleLink = nil
    caretScroll.stop()
    typing.handMoved()
    zooms.phase = .following(pinch(about: roomPoint(of: event)))
    zooms.pinch = PinchReading(at: event.timestamp)
    picture.holdsDrawable = true
  }

  private func movePinch(_ event: NSEvent, fit: CGFloat) {
    guard case .following(var pinch) = zooms.phase, var reading = zooms.pinch else {
      return
    }
    reading.step(event.magnification, at: event.timestamp)
    zooms.pinch = reading
    pinch.shown = StageZoom.shown(pinch.asked(at: reading.spread), fit: fit, gives: !reduceMotion())
    zooms.phase = .following(pinch)
    show(pinch)
    zoomMoved(by: .hand)
  }

  private func endPinch(_ event: NSEvent, fit: CGFloat) {
    guard case .following(let pinch) = zooms.phase, let reading = zooms.pinch else {
      return
    }
    let speed = reduceMotion() ? .zero : reading.speed(liftedAt: event.timestamp)
    zooms.pinch = nil
    let landing = StageZoom.landing(pinch.shown, speed: speed, fit: fit)
    settle(self.pinch(about: pinch.at), to: landing, speed: speed, by: .hand)
  }

  // The picture laid out at the pinch's zoom, its anchor where it stands.
  private func show(_ pinch: StagePinch) {
    guard let scroll = scroll(at: pinch.shown) else {
      return
    }
    let offset = CGPoint(
      x: pinch.anchor.x * scroll.size.width - pinch.at.x,
      y: pinch.anchor.y * scroll.size.height - pinch.at.y
    )
    place(at: pinch.shown, offset: offset)
  }

  // A zoom let go, or asked for, comes to rest at `target` about its anchor: the other Mac is asked at once for what
  // will show there, and the picture settles there on a spring with no bounce, laid out afresh at each refresh. With
  // Reduce Motion, or where there is no way to go, it is there at once.
  private func settle(_ pinch: StagePinch, to target: StageZoom, speed: CGFloat, by mover: ZoomHint.Mover) {
    guard let fit = fitValue, let scroll = scroll(at: target.value(fit: fit)) else {
      stopZooming()
      return
    }
    let room = zoomRoom
    let frame = CGRect(origin: .zero, size: room)
    let landed = ZoomLanding(
      pinch,
      at: target.value(fit: fit),
      stands: (frame, room),
      scroll: scroll,
      picture: picture.frame.size,
      coverTop: .zero,
      middle: nil
    )
    let motion = landed.settle(
      from: 1,
      showing: CGPoint(x: -scrolledTo.x, y: -scrolledTo.y),
      in: frame,
      speed: speed,
      response: Motion.zoomSettle
    )
    settleLink?.invalidate()
    settleLink = nil
    zooms.settlesFrom = pinch.laidOut
    zooms.settlesTo = target
    zooms.phase = .settling(landed, motion, began: nil, by: mover)
    picture.holdsDrawable = true
    ask(shown: target == .fit ? nil : landed.part.rect, value: target.value(fit: fit))
    guard !reduceMotion(), pinch.laidOut > 0 else {
      rest(at: landed, by: mover)
      return
    }
    let link = displayLink(target: self, selector: #selector(stepSettle(_:)))
    link.add(to: .main, forMode: .common)
    settleLink = link
  }

  @objc private func stepSettle(_ link: CADisplayLink) {
    stepSettle(at: link.targetTimestamp, after: link.timestamp)
  }

  /// Steps the settle under way to the refresh shown at `time`, on the refreshes' clock, in seconds; one no refresh
  /// has stepped yet begins at `last`, the refresh before. At rest, the zoom ends there.
  ///
  /// - Parameters:
  ///   - time: When the refresh shows.
  ///   - last: When the refresh before it showed.
  func stepSettle(at time: CFTimeInterval, after last: CFTimeInterval) {
    guard case .settling(let landed, let motion, let began, let mover) = zooms.phase else {
      return
    }
    let start = began ?? last
    zooms.phase = .settling(landed, motion, began: start, by: mover)
    let step = motion.step(at: time - start)
    guard !step.rests else {
      rest(at: landed, by: mover)
      return
    }
    place(at: zooms.settlesFrom * step.scale, offset: step.offset)
    zoomMoved(by: mover)
  }

  // A settle came to rest: the picture is laid out at the zoom it rests at, at Fit as Fit lays it out, the other Mac is
  // asked for what shows, and the person's choice is the visit's and the display's to keep.
  private func rest(at landed: ZoomLanding, by mover: ZoomHint.Mover) {
    let target = zooms.settlesTo
    let before = zooms.zoom
    stopZooming()
    if target == .fit {
      zooms.zoom = .fit
      zooms.laidOut = nil
      picture.isScrolling = false
    } else if let fit = fitValue {
      place(at: target.value(fit: fit), offset: landed.offset)
      zooms.zoom = target
    }
    relayOut()
    zoomMoved(by: mover)
    if before.scale != zooms.zoom.scale {
      typing.chose(zooms.zoom.scale, sizes: typingSizes)
      fitWaits = false
      scaleTurn &+= 1
      tellFocus()
    }
    tellZoom()
    keepShownZoom()
  }
}
