import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// A zoom let go, or asked for, comes to rest at `target` about its anchor, or with `middle` in the middle of what
  /// shows: the other Mac is asked at once for what will show there, and the picture settles there on a spring with no
  /// bounce, from where it shows at `speed`, and for a settle sent on at `drift`. With Reduce Motion it is there at
  /// once, and where nothing is left that shows, it rests at once. One `chosen` through Fit or 100%, or a zoom to type,
  /// comes to rest as no new choice.
  ///
  /// A zoom out past the picture showing, with no picture of the whole display under it, goes at once as far as that
  /// picture covers, so the edges it opens never show empty, and on from there once a picture of the part it asked for
  /// shows, as a new session begins, or after ``Motion/zoomOutHold`` at most: it never waits for the other Mac to start
  /// moving. Only one held where it already stands at the edge stays still meanwhile.
  ///
  /// - Parameters:
  ///   - pinch: The zoom, from what shows now.
  ///   - target: The zoom it rests at.
  ///   - middle: The middle of what shows there, as shares of the display; nil to rest about the zoom's anchor.
  ///   - speed: How fast the zoom grows as it sets off, as a share of itself a second.
  ///   - drift: How fast what shows moves as it sets off, in points a second, for a settle sent on from another, so
  ///     it keeps its speed on the screen; nil for as the zoom carries it about its anchor.
  ///   - mover: What zooms it.
  ///   - chosen: Whether it is Fit or 100% chosen, or a zoom to type.
  ///   - holds: Whether a zoom out may be held at the edge of the picture showing.
  func settle(
    _ pinch: PicturePinch,
    to target: PictureZoom,
    middle: CGPoint? = nil,
    speed: CGFloat,
    drift: CGPoint? = nil,
    by mover: ZoomHint.Mover,
    chosen: Bool = false,
    holds: Bool = true
  ) {
    guard let fit = fitValue, let landed = landing(pinch, at: target.value(fit: fit), middle: middle) else {
      stopZooming()
      return
    }
    defer {
      tellZoom()
    }
    let motion = way(to: landed, speed: speed, drift: drift)
    settleLink?.invalidate()
    settleLink = nil
    // Held already for the same ask, as Fit chosen again on its way there, it stays held for the picture on its way.
    let heldFor = zooms.settleHold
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
    let opens = target == .fit ? Self.whole : landed.part.rect
    let covered = MoveAsk.covers(opens, drawn: placing.shownShare, whole: placing.stills.cover.whole != nil)
    let asked = zooms.ask.region
    let awaited = placing.awaitedPart
    let stillHeld = heldFor.flatMap { $0.asked == asked ? $0 : nil }
    // It is held only for a picture on its way, as the ask went now or a generation of the part waits for its first.
    guard holds, target.value(fit: fit) < pinch.laidOut, !covered, let shown = placing.shown, shown.region != asked,
      told || stillHeld != nil || awaited.map({ $0.region == asked }) == true
    else {
      startSettle()
      return
    }
    let cap = after(Motion.zoomOutHold) { pane in
      pane.goOn()
    }
    let onward = PaneZooming.Onward(target: target, about: pinch.at, middle: middle, mover: mover, chosen: chosen)
    zooms.hold(stillHeld ?? SettleHold(asked: asked, placed: awaited), onward: onward, cap: cap)
    guard let edge = edge(of: pinch, towards: target.value(fit: fit), middle: middle),
      let near = landing(pinch, at: edge, middle: middle)
    else {
      return
    }
    zooms.settlesTo = PictureZoom(edge, fit: fit)
    zooms.phase = .settling(near, way(to: near, speed: speed, drift: drift), began: nil, by: mover)
    startSettle()
  }

  /// A generation's pictures show: a zoom out held for a picture of their part goes on.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - region: The part of the display they show; nil for all of it.
  func revealed(_ generation: UInt32, showing region: Region?) {
    if zooms.settleHold?.releases(generation, showing: region) == true {
      goOn()
    }
  }

  /// A zoom out held at the edge of the picture showing goes on to where it rests, from where it shows at the speed it
  /// has there.
  func goOn() {
    guard let onward = zooms.onward else {
      return
    }
    let speed = settleLink == nil ? .zero : zooms.phase.speed(at: CACurrentMediaTime())
    settle(
      pinch(about: onward.about),
      to: onward.target,
      middle: onward.middle,
      speed: speed,
      by: onward.mover,
      chosen: onward.chosen,
      holds: false
    )
  }

  /// What shows changed under a zoom under way, as the room or this Mac's screen did: it shows the same of the display
  /// at the same zoom in the room as it is now; a pinch goes on from there, and a settle sets off afresh from there,
  /// at the speed it has, for where it rests as the room stands now, so it never jumps as it comes to rest.
  func zoomUnderWayMoved() {
    switch zooms.phase {
    case .idle:
      return
    case .following(let pinch):
      show(pinch)
    case .settling(let landed, _, _, let mover):
      let speed = settleLink == nil ? .zero : zooms.phase.speed(at: CACurrentMediaTime())
      showAgain()
      if let onward = zooms.onward {
        settle(
          pinch(about: onward.about),
          to: onward.target,
          middle: onward.middle,
          speed: speed,
          by: onward.mover,
          chosen: onward.chosen
        )
        return
      }
      let target = zooms.settlesTo
      let room = zoomRoom
      settle(
        pinch(about: CGPoint(x: room.width / 2, y: room.height / 2)),
        to: target,
        middle: target == .fit ? nil : landed.part.middle,
        speed: speed,
        by: mover,
        chosen: zooms.settleChosen
      )
    }
  }

  // A zoom under way shows the same middle of the display at the same zoom, at this Mac's pixels now.
  private func showAgain() {
    guard let shown = zooms.shown, let middle = shownPart?.middle, let scroll = scroll(at: shown.value, whole: false)
    else {
      return
    }
    show(at: shown.value, offset: ShownPart.offset(middle: middle, room: zoomRoom, picture: scroll.size))
  }

  /// A settle under way starts moving, or with Reduce Motion is there at once.
  func startSettle() {
    guard case .settling(let landed, _, _, let mover) = zooms.phase, settleLink == nil else {
      return
    }
    guard !reduceMotion() else {
      arrive(at: landed, by: mover)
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
      arrive(at: landed, by: mover)
      return
    }
    show(at: zooms.settlesFrom * step.scale, offset: step.offset)
    zoomMoved(by: mover)
  }

  // Where a zoom from what shows now rests at `value`: about the zoom's anchor, or with `middle` in the middle of what
  // shows.
  private func landing(_ pinch: PicturePinch, at value: CGFloat, middle: CGPoint?) -> ZoomLanding? {
    guard let scroll = scroll(at: value) else {
      return nil
    }
    let room = zoomRoom
    return ZoomLanding(
      pinch,
      at: value,
      stands: (CGRect(origin: .zero, size: room), room),
      scroll: scroll,
      picture: shownSize,
      coverTop: .zero,
      middle: middle
    )
  }

  // The way to `landed` from where the picture shows now, setting off at `speed`, and what shows at `drift`; quicker
  // for a short way than a long one.
  private func way(to landed: ZoomLanding, speed: CGFloat, drift: CGPoint?) -> ZoomSettle {
    landed.settle(
      from: 1,
      showing: CGPoint(x: -scrolledTo.x, y: -scrolledTo.y),
      in: CGRect(origin: .zero, size: zoomRoom),
      speed: speed,
      drift: drift,
      response: Motion.zoomSettle,
      snap: Motion.zoomSnap
    )
  }

  // The zoom between the one shown and `value` furthest out that shows only what the picture showing covers, as a zoom
  // out on its way there would show it; nil where what shows now already leaves it, or none is further out than now.
  private func edge(of pinch: PicturePinch, towards value: CGFloat, middle: CGPoint?) -> CGFloat? {
    guard let drawn = placing.shownShare else {
      return nil
    }
    // Within the picture showing itself, never into the slack a move is allowed past it, as what shows at rest is
    // rounded to whole pixels.
    let covers = { (zoom: CGFloat) in
      self.landing(pinch, at: zoom, middle: middle)
        .map { drawn.contains($0.part.rect) } ?? false
    }
    guard value > 0, pinch.laidOut > value, covers(pinch.laidOut) else {
      return nil
    }
    var bounds = (out: log(value), shown: log(pinch.laidOut))
    for _ in 0..<Self.edgeSteps {
      let half = (bounds.out + bounds.shown) / 2
      if covers(exp(half)) {
        bounds.shown = half
      } else {
        bounds.out = half
      }
    }
    let edge = exp(bounds.shown)
    return edge < pinch.laidOut ? edge : nil
  }

  // The halvings the edge of the picture showing is found in: a sixty-five-thousandth of the way in log zoom, well
  // under a pixel at any zoom.
  private static let edgeSteps = 16

  // A settle came to its end: held at the edge of the picture showing, it stays there laid out until it goes on; else
  // it rests.
  private func arrive(at landed: ZoomLanding, by mover: ZoomHint.Mover) {
    guard zooms.onward != nil else {
      rest(at: landed, by: mover)
      return
    }
    settleLink?.invalidate()
    settleLink = nil
    place(at: zooms.settlesFrom * landed.scale, offset: landed.offset)
    zoomMoved(by: mover)
  }

  // Whether a settle has nothing left that shows: its size and its scroll each within half of one of this Mac's pixels
  // of where they rest, as a pinch let go where it stood, so it rests at once rather than stepping a spring that
  // moves nothing.
  private func rests(_ motion: ZoomSettle) -> Bool {
    let size = shownSize
    let pixel = 1 / picture.scale.factor
    let grows = abs(motion.toScale - motion.fromScale) * max(size.width, size.height)
    let moves = max(abs(motion.toOffset.x - motion.fromOffset.x), abs(motion.toOffset.y - motion.fromOffset.y))
    return grows < pixel / 2 && moves < pixel / 2
  }

  // All of the display, as shares of it.
  private static let whole = CGRect(x: 0, y: 0, width: 1, height: 1)

  // A settle came to rest: the picture is laid out at the zoom it rests at, at Fit as Fit lays it out, the other Mac is
  // asked for what shows, and the person's choice is the visit's and the display's to keep.
  private func rest(at landed: ZoomLanding, by mover: ZoomHint.Mover) {
    // As the room's Fit stands now: a screen of another scale or a larger room may have made it overtake the zoom the
    // settle set out for, which then rests at Fit.
    let target = fitValue.map { PictureZoom(zooms.settlesTo.value(fit: $0), fit: $0) } ?? zooms.settlesTo
    let before = zooms.zoom
    // Laid out once, where it rests, from as it was laid out before.
    showAsLaidOut()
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
