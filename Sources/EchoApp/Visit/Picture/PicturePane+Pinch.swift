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
    let target = PictureZoom.quarterStep(from: value, fit: fit, in: zoomingIn)
    zoom(to: target, about: nil)
  }

  /// Zooms to `target` on the settle spring, about `point` of what shows, its middle for none. A settle under way
  /// goes on there from where it shows at the speed it has; a pinch under way keeps the zoom.
  ///
  /// - Parameters:
  ///   - target: The zoom.
  ///   - point: What stays where it is, from the top left of what shows; nil for its middle.
  func zoom(to target: PictureZoom, about point: CGPoint?) {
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

  /// Fit or 100% chosen, by the person or by a zoom to type, on the settle spring from where the picture shows at the
  /// speed it has: 100% from Fit opens at the picture's top left, where the other Mac's menu bar is, a zoom to type
  /// about its place, and 100% from another zoom about the middle of what shows. Already resting there, nothing moves.
  ///
  /// - Parameters:
  ///   - target: Fit, or 100%.
  ///   - place: The place a zoom to type stands about, as shares of the display; nil for none.
  ///   - mover: What zooms it.
  func spring(to target: PictureZoom, about place: CGPoint?, by mover: ZoomHint.Mover) {
    guard let fit = fitValue, let scroll = scroll(at: target.value(fit: fit)) else {
      return
    }
    if zooms.phase.isIdle, zooms.zoom == target, target == .fit || zooms.laidOut == target.value(fit: fit) {
      return
    }
    let room = zoomRoom
    let middle: CGPoint? =
      if target == .fit {
        nil
      } else if let place {
        place
      } else if aimedZoom == .fit {
        CGPoint(x: room.width / 2 / scroll.size.width, y: room.height / 2 / scroll.size.height)
      } else {
        shownPart?.middle ?? PaneZooming.centre
      }
    let speed = zooms.phase.speed(at: CACurrentMediaTime())
    let pinch = pinch(about: CGPoint(x: room.width / 2, y: room.height / 2))
    settle(pinch, to: target, middle: middle, speed: speed, by: mover, chosen: true)
  }

  // A zoom from what shows now, holding the point of the picture under `point` of what shows.
  private func pinch(about point: CGPoint) -> PicturePinch {
    let value = shownValue ?? 1
    let offset = scrolledTo
    let size = picture.frame.size
    let anchor = CGPoint(
      x: size.width > 0 ? (point.x + offset.x) / size.width : PaneZooming.centre.x,
      y: size.height > 0 ? (point.y + offset.y) / size.height : PaneZooming.centre.y
    )
    return PicturePinch(anchor: anchor, from: value, laidOut: value, shown: value, at: point)
  }

  /// Where an event is, from the top left of what shows.
  ///
  /// - Parameter event: The event.
  /// - Returns: Its point.
  func roomPoint(of event: NSEvent) -> CGPoint {
    let clip = scroller.contentView
    let point = clip.convert(event.locationInWindow, from: nil)
    return CGPoint(x: point.x - clip.bounds.minX, y: clip.bounds.maxY - point.y)
  }

  /// A step of a pinch on the trackpad: it zooms about the pointer, which stays still, the picture following the
  /// fingers counted from their landing and giving a little past either end; let go, it is carried on by its speed
  /// onto where it comes to rest (``PictureZoom/landing(_:speed:fit:)``) and settles there.
  ///
  /// - Parameter event: The pinch's step.
  func pinched(_ event: NSEvent) {
    switch event.phase {
    case .began:
      beginPinch(at: roomPoint(of: event), time: event.timestamp)
    case .changed:
      if zooms.pinch == nil {
        beginPinch(at: roomPoint(of: event), time: event.timestamp)
      }
      movePinch(event.magnification, time: event.timestamp)
    case .ended, .cancelled:
      endPinch(time: event.timestamp)
    default:
      break
    }
  }

  /// A step of a scroll that zooms the picture, as one with ⌘ while watching does (``ScrollRoute``): a trackpad's,
  /// from its start to its end, zooms about the pointer as a pinch does, ``PictureZoom/scrollStep`` points zooming by a
  /// quarter, up zooming in, and settles where it ends, with no flick; each step of a mouse's wheel zooms there on the
  /// settle spring, from where a zoom under way goes, ``PictureZoom/lineStep`` points a line where it has no fine
  /// steps. Either rests on Fit or 100% near one and never passes Fit or the most. The coast after a trackpad's lift
  /// zooms nothing.
  ///
  /// - Parameter event: The scroll's step.
  func scrollZoomed(_ event: NSEvent) {
    guard event.momentumPhase.isEmpty else {
      return
    }
    let factor = PictureZoom.scrolled(event.scrollingDeltaY, lines: !event.hasPreciseScrollingDeltas)
    switch event.phase {
    case .began:
      beginPinch(at: roomPoint(of: event), time: event.timestamp)
      movePinch(factor - 1, time: event.timestamp)
    case .changed:
      if zooms.pinch == nil {
        beginPinch(at: roomPoint(of: event), time: event.timestamp)
      }
      movePinch(factor - 1, time: event.timestamp)
    case .ended, .cancelled:
      letGo(speed: .zero)
    case []:
      guard event.scrollingDeltaY != 0, let fit = fitValue, let value = aimedValue else {
        return
      }
      let target = PictureZoom.landing(value * factor, fit: fit, restsBetween: true)
      zoom(to: target, about: roomPoint(of: event))
    default:
      break
    }
  }

  /// The fingers land, the pointer at `point`, from the top left of what shows, at `time`, in seconds.
  ///
  /// - Parameters:
  ///   - point: Where the pointer is.
  ///   - time: When.
  func beginPinch(at point: CGPoint, time: TimeInterval) {
    settleLink?.invalidate()
    settleLink = nil
    zooms.dropHold()
    caretScroll.stop()
    typing.handMoved()
    zooms.phase = .following(pinch(about: point))
    zooms.pinch = PinchReading(at: time)
  }

  /// A step of the pinch, growing it by `magnification`, at `time`, in seconds.
  ///
  /// - Parameters:
  ///   - magnification: The share the step grows the spread by.
  ///   - time: When.
  func movePinch(_ magnification: CGFloat, time: TimeInterval) {
    guard let fit = fitValue, case .following(var pinch) = zooms.phase, var reading = zooms.pinch else {
      return
    }
    reading.step(magnification, at: time)
    zooms.pinch = reading
    pinch.shown = PictureZoom.shown(pinch.asked(at: reading.spread), fit: fit, gives: !reduceMotion())
    zooms.phase = .following(pinch)
    show(pinch)
    zoomMoved(by: .hand)
  }

  /// The fingers lift at `time`, in seconds: the zoom is carried on by its speed to where it rests, which on a Mac may
  /// be between Fit and 100% however near the two are, and settles there.
  ///
  /// - Parameter time: When.
  func endPinch(time: TimeInterval) {
    letGo(speed: reduceMotion() ? .zero : zooms.pinch?.speed(liftedAt: time) ?? .zero)
  }

  // A zoom by hand let go at `speed`, in log zoom a second, is carried on by it to where it rests, and settles there.
  private func letGo(speed: CGFloat) {
    guard let fit = fitValue, case .following(let pinch) = zooms.phase, zooms.pinch != nil else {
      return
    }
    zooms.pinch = nil
    let landing = PictureZoom.landing(pinch.shown, speed: speed, fit: fit, restsBetween: true)
    settle(self.pinch(about: pinch.at), to: landing, speed: speed, by: .hand)
  }

  // The picture laid out at the pinch's zoom, its anchor where it stands.
  private func show(_ pinch: PicturePinch) {
    guard let scroll = scroll(at: pinch.shown) else {
      return
    }
    let offset = CGPoint(
      x: pinch.anchor.x * scroll.size.width - pinch.at.x,
      y: pinch.anchor.y * scroll.size.height - pinch.at.y
    )
    place(at: pinch.shown, offset: offset)
  }

  // A zoom let go, or asked for, comes to rest at `target` about its anchor, or with `middle` in the middle of what
  // shows: the other Mac is asked at once for what will show there, and the picture settles there on a spring with no
  // bounce, laid out afresh at each refresh. With Reduce Motion, or where there is no way to go, it is there at once.
  // One `chosen` through Fit or 100% is no new choice as it rests.
  private func settle(
    _ pinch: PicturePinch,
    to target: PictureZoom,
    middle: CGPoint? = nil,
    speed: CGFloat,
    by mover: ZoomHint.Mover,
    chosen: Bool = false
  ) {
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
      middle: middle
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
    zooms.dropHold()
    zooms.settlesFrom = pinch.laidOut
    zooms.settlesTo = target
    zooms.settleChosen = chosen
    zooms.phase = .settling(landed, motion, began: nil, by: mover)
    let told = ask(shown: target == .fit ? nil : landed.part.rect, value: target.value(fit: fit))
    guard pinch.laidOut > 0, !rests(motion) else {
      rest(at: landed, by: mover)
      return
    }
    // Out past the picture showing, with no picture of the whole display under it, the settle waits for a picture
    // of the part asked for to show, moving or with Reduce Motion, so the edges it opens never show empty: until then
    // the picture showing stays over the room. It waits only for one on its way, as the ask went now or a generation
    // of the part waits for its first picture, and never past ``Motion/zoomOutHold``; a new session, another zoom,
    // display or visit ends the wait.
    let opens = target == .fit ? Self.whole : landed.part.rect
    let covered = MoveAsk.covers(opens, drawn: placing.shownShare, whole: placing.stills.cover.whole != nil)
    let asked = zooms.ask.region
    let awaited = placing.awaitedPart
    guard target.value(fit: fit) < pinch.laidOut, !covered, let shown = placing.shown, shown.region != asked,
      told || awaited.map({ $0.region == asked }) == true
    else {
      startSettle()
      return
    }
    let cap = after(Motion.zoomOutHold) { pane in
      pane.startSettle()
    }
    zooms.hold(SettleHold(asked: asked, placed: awaited), cap: cap)
  }

  /// A generation's pictures show: a settle held for a picture of their part starts.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - region: The part of the display they show; nil for all of it.
  func revealed(_ generation: UInt32, showing region: Region?) {
    if zooms.settleHold?.releases(generation, showing: region) == true {
      startSettle()
    }
  }

  /// A settle under way starts moving, if it is still to, or with Reduce Motion comes to rest at once: at once, or
  /// once the picture it waited for shows.
  func startSettle() {
    guard case .settling(let landed, _, _, let mover) = zooms.phase, settleLink == nil else {
      return
    }
    zooms.dropHold()
    guard !reduceMotion() else {
      rest(at: landed, by: mover)
      return
    }
    let link = displayLink(target: self, selector: #selector(stepSettle(_:)))
    link.add(to: .main, forMode: .common)
    settleLink = link
  }

  // Whether a settle has nothing left that shows: its size and its scroll each within half of one of this Mac's pixels
  // of where they rest, as a pinch let go where it stood, so it rests at once rather than stepping a spring that
  // moves nothing.
  private func rests(_ motion: ZoomSettle) -> Bool {
    let size = picture.frame.size
    let pixel = 1 / picture.scale.factor
    let grows = abs(motion.toScale - motion.fromScale) * max(size.width, size.height)
    let moves = max(abs(motion.toOffset.x - motion.fromOffset.x), abs(motion.toOffset.y - motion.fromOffset.y))
    return grows < pixel / 2 && moves < pixel / 2
  }

  // All of the display, as shares of it.
  private static let whole = CGRect(x: 0, y: 0, width: 1, height: 1)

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
    // As the room's Fit stands now: a screen of another scale or a larger room may have made it overtake the zoom the
    // settle set out for, which then rests at Fit.
    let target = fitValue.map { PictureZoom(zooms.settlesTo.value(fit: $0), fit: $0) } ?? zooms.settlesTo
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
    if before.scale != zooms.zoom.scale, mover == .hand, !zooms.settleChosen {
      typing.chose(zooms.zoom.scale, sizes: typingSizes)
      fitWaits = false
      scaleTurn &+= 1
    }
    tellFocus()
    tellZoom()
    switch mover {
    case .hand:
      keepShownZoom()
    case .typing:
      // The caret may have moved while the zoom to type came: it is kept in sight from where it rests.
      act(typing.look(at: elapsed(), in: typingRoom))
    }
  }
}
