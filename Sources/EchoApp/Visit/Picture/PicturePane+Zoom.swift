import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// What the scroll view shows of the picture, in points.
  var zoomRoom: CGSize {
    scroller.contentSize
  }

  /// Fit, in this Mac's pixels for each of the other Mac's: the picture's width at Fit over its width at 100%; nil
  /// before a display shows.
  var fitValue: CGFloat? {
    guard let actualSize, actualSize.width > 0 else {
      return nil
    }
    return PictureFit.frame(display: picture.shape, in: zoomRoom).width / actualSize.width
  }

  /// The zoom that shows now, in this Mac's pixels for each of the other Mac's: as laid out past Fit, else Fit.
  var shownValue: CGFloat? {
    zooms.laidOut ?? fitValue
  }

  /// The zoom the picture is on its way to: where a settle under way comes to rest, else what shows.
  var aimedValue: CGFloat? {
    guard let fit = fitValue else {
      return nil
    }
    if case .settling = zooms.phase {
      return zooms.settlesTo.value(fit: fit)
    }
    return zooms.laidOut ?? fit
  }

  /// Where the scroll view is scrolled to: the top left of what shows, in the picture's points from its own top left,
  /// less than zero where the picture stands in from the room's edge.
  var scrolledTo: CGPoint {
    let shown = scroller.contentView.bounds
    return CGPoint(x: shown.minX, y: picture.frame.height - shown.maxY)
  }

  /// What of the display shows while the picture is laid out past Fit; nil at Fit.
  var shownPart: ShownPart? {
    guard !laysOutFit else {
      return nil
    }
    return ShownPart(offset: scrolledTo, room: zoomRoom, picture: picture.frame.size)
  }

  /// The pixels all of the display takes at the zoom laid out: never more than the display's own, as the other Mac
  /// never sends more.
  var wholePixels: CGSize {
    let shape = picture.shape
    let share = min(zooms.laidOut ?? 1, 1)
    return CGSize(width: round(shape.width * share), height: round(shape.height * share))
  }

  /// How the picture scrolls laid out at `value` in the room: its size on whole pixels, and the room either side while
  /// it is smaller than what shows, which keeps it in the middle.
  ///
  /// - Parameter value: The zoom.
  /// - Returns: The scroll; nil before a display shows.
  func scroll(at value: CGFloat) -> PictureScroll? {
    guard let actualSize else {
      return nil
    }
    let pixels = convertToBacking(NSSize(width: actualSize.width * value, height: actualSize.height * value))
    let size = convertFromBacking(NSSize(width: round(pixels.width), height: round(pixels.height)))
    let room = zoomRoom
    let margin = CGSize(
      width: max(.zero, (room.width - size.width) / 2),
      height: max(.zero, (room.height - size.height) / 2)
    )
    return PictureScroll(size: size, margin: margin)
  }

  /// Lays the picture out at `value`, scrolled as near `offset` as it lets: what follows the picture, its corners,
  /// stills, map and hint, follows it.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - offset: The top left of what shows, in the picture's points at that zoom.
  func place(at value: CGFloat, offset: CGPoint) {
    guard let scroll = scroll(at: value) else {
      return
    }
    let opens = laysOutFit
    zooms.laidOut = value
    picture.isScrolling = true
    picture.frame = NSRect(origin: .zero, size: scroll.size)
    scrollPicture(to: scroll.offset(offset, room: zoomRoom))
    if opens {
      needsLayout = true
    }
    roundCorners()
    placeStills()
    showMap()
  }

  /// Scrolls so `offset` is the top left of what shows.
  ///
  /// - Parameter offset: The top left, in the picture's points.
  func scrollPicture(to offset: CGPoint) {
    picture.scroll(NSPoint(x: offset.x, y: picture.frame.height - offset.y - zoomRoom.height))
  }

  /// The zoom rests at `value` with its top left at `topLeft`, as 100% opens from Fit.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - topLeft: The top left of what shows.
  func lay(at value: CGFloat, topLeft: CGPoint) {
    guard let fit = fitValue else {
      return
    }
    place(at: value, offset: topLeft)
    zooms.zoom = StageZoom(value, fit: fit)
  }

  /// The zoom rests at `value` with `middle` in the middle of what shows.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - middle: The middle, as shares of the display.
  ///   - fit: The room's Fit.
  func lay(at value: CGFloat, middle: CGPoint, fit: CGFloat) {
    let zoom = StageZoom(value, fit: fit)
    guard zoom != .fit, let scroll = scroll(at: zoom.value(fit: fit)) else {
      zooms.zoom = .fit
      zooms.laidOut = nil
      return
    }
    place(at: zoom.value(fit: fit), offset: ShownPart.offset(middle: middle, room: zoomRoom, picture: scroll.size))
    zooms.zoom = zoom
  }

  /// Lays the zoom out again where the room or this Mac's screen changed under it, keeping the middle of what shows.
  func relayZoom() {
    guard let fit = fitValue, let value = zooms.laidOut else {
      return
    }
    lay(at: value, middle: shownPart?.middle ?? PaneZooming.centre, fit: fit)
    if laysOutFit {
      picture.isScrolling = false
    }
  }

  /// Follows the picture's pinches, the map's clicks and drags, and the scroll view's moves.
  func followZoom() {
    picture.onPinch = { [weak self] event in
      self?.pinched(event)
    }
    map.clicked = { [weak self] in
      self?.mapClicked()
    }
    map.dragged = { [weak self] middle in
      self?.moveView(to: middle)
    }
    map.lifted = { [weak self] in
      self?.viewRests()
    }
    scroller.contentView.postsBoundsChangedNotifications = true
    let centre = NotificationCenter.default
    centre.addObserver(
      self,
      selector: #selector(viewMoved),
      name: NSView.boundsDidChangeNotification,
      object: scroller.contentView
    )
    centre.addObserver(
      self,
      selector: #selector(liveScrollStarted),
      name: NSScrollView.willStartLiveScrollNotification,
      object: scroller
    )
    centre.addObserver(
      self,
      selector: #selector(liveScrollEnded),
      name: NSScrollView.didEndLiveScrollNotification,
      object: scroller
    )
  }

  /// A visit begins: no zoom, no pinch or settle, no stills, map or hint, nothing asked of a part.
  func zoomStartsOver() {
    stopZooming()
    let placings = zooms.placings &+ 1
    zooms = PaneZooming()
    zooms.placings = placings
    swapTimer?.cancel()
    hintTimer?.cancel()
    lastDrawn.forget()
    stills.forget(over: metalLayer, shows: false)
    picture.part = nil
    hint.hide()
    map.hide()
  }

  /// Stops any pinch or settle under way where it shows: the picture's drawable follows it again.
  func stopZooming() {
    settleLink?.invalidate()
    settleLink = nil
    zooms.phase = .idle
    zooms.pinch = nil
    picture.holdsDrawable = false
  }

  /// Another display shows: every picture of the one before goes, with what was asked of it.
  func otherDisplay() {
    stopZooming()
    zooms.placings &+= 1
    zooms.parts = []
    zooms.ask.forget()
    swapTimer?.cancel()
    lastDrawn.forget()
    stills.forget(over: metalLayer, shows: leftOutDone)
    picture.part = nil
  }

  /// Takes the zoom kept for `display`, or Fit where none is: it opens about the middle it was left at.
  ///
  /// - Parameter display: The display.
  func takeKeptZoom(of display: DisplayInfo) {
    let kept = keptZoom(display.id)
    zooms.zoom = .fit
    zooms.laidOut = nil
    picture.isScrolling = false
    guard let kept, let fit = fitValue else {
      return
    }
    lay(at: CGFloat(kept.zoom), middle: kept.middle, fit: fit)
    picture.isScrolling = !laysOutFit
    if !laysOutFit {
      zoomMoved(by: .hand)
    }
  }

  /// The visit is told where the zoom stands, if that changed since it was last told.
  func tellZoom() {
    guard let fit = fitValue else {
      return
    }
    let standing = ZoomStanding(zooms.zoom, fit: fit)
    guard standing != zooms.told else {
      return
    }
    zooms.told = standing
    events.zoomed(standing)
  }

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

  /// The view moved, by hand or by a zoom: the hint says the zoom while the person moves it, and goes a moment after.
  ///
  /// - Parameter mover: What moved it.
  func zoomMoved(by mover: ZoomHint.Mover) {
    showMap()
    guard let fit = fitValue, let value = shownValue else {
      return
    }
    let now = elapsed()
    guard zooms.hint.moved(by: mover, at: now) else {
      return
    }
    let room = scroller.frame
    hint.show(ViewerWords.zoomHint(value, fit: fit), in: room, reduceMotion: reduceMotion())
    hintTimer?.cancel()
    guard let wait = zooms.hint.goes(after: now) else {
      return
    }
    hintTimer = after(wait) { pane in
      pane.zooms.hint.went()
      pane.hint.hide()
    }
  }

  /// The map stands in the top trailing corner below the speaker while the picture shows past Fit, with the part that
  /// shows; it goes at Fit.
  func showMap() {
    let zoomed = (zooms.laidOut ?? .zero) > (fitValue ?? .infinity)
    let shows = ZoomMap.shows(zoomed: zoomed, typing: false)
    defer {
      dropStats(shows)
    }
    guard shows else {
      map.hide()
      return
    }
    let size = ZoomMap.size(picture.shape)
    let area = CGRect(origin: .zero, size: bounds.size)
    let speaker = ZoomMap.speakerRoom(in: area)
    let corner = ZoomMap.corner(
      CGPoint(x: area.maxX - ViewerLayout.soundInset, y: area.minY + ViewerLayout.soundInset),
      reach: area.maxX - ViewerLayout.soundInset,
      clearOf: speaker
    )
    let frame = CGRect(
      x: corner.x - size.width,
      y: bounds.height - corner.y - size.height,
      width: size.width,
      height: size.height
    )
    let shown = shownPart?.rect ?? CGRect(x: 0, y: 0, width: 1, height: 1)
    map.show(shown, frame: frame, reduceMotion: reduceMotion())
  }

  // A click on the map: back to Fit, on the settle spring.
  private func mapClicked() {
    zoom(to: .fit, about: nil)
  }

  /// Moves the zoomed view to have `middle`, as shares of the display, in the middle of what shows, as a drag in the
  /// map asks. It is the person's move: the caret isn't followed until they type.
  ///
  /// - Parameter middle: The place.
  func moveView(to middle: CGPoint) {
    guard zooms.phase.isIdle, !laysOutFit, let value = zooms.laidOut, let scroll = scroll(at: value) else {
      return
    }
    caretScroll.stop()
    typing.handMoved()
    scrollsLive = true
    let offset = ShownPart.offset(middle: middle, room: zoomRoom, picture: scroll.size)
    scrollPicture(to: scroll.offset(offset, room: zoomRoom))
  }

  /// The view came to rest after the person moved it: the other Mac is asked for what shows, and the display keeps it.
  func viewRests() {
    scrollsLive = false
    reportViewport()
    keepShownZoom()
  }

  @objc private func viewMoved(_ notification: Notification) {
    guard !laysOutFit else {
      return
    }
    placeStills()
    showMap()
    // The other Mac is asked for what shows as it rests, and while the view moves only as it nears the part's edge.
    if zooms.phase.isIdle {
      reportViewport()
    }
  }

  @objc private func liveScrollStarted(_ notification: Notification) {
    scrollsLive = true
  }

  @objc private func liveScrollEnded(_ notification: Notification) {
    viewRests()
  }

  /// What shows of the picture changed size under a zoom past Fit, as the window was resized or entered full screen:
  /// the zoom is laid out again about the middle of what shows, and the map and hint stand in the new room.
  func zoomRoomChanged() {
    let room = zoomRoom
    guard room != zooms.room else {
      return
    }
    zooms.room = room
    if !laysOutFit, zooms.phase.isIdle {
      relayZoom()
    }
    showMap()
  }

  /// Keeps the zoom for the display shown, about the middle of what shows, or forgets it at Fit.
  func keepShownZoom() {
    guard let display else {
      return
    }
    let kept = zooms.laidOut.map { KeptZoom(zoom: $0, middle: shownPart?.middle ?? PaneZooming.centre) }
    keepZoom(display.id, kept)
  }

  /// The stills stand where they show in the picture as laid out now.
  func placeStills() {
    stills.place(picture.frame(of:), region: picture.part?.region)
  }

  /// Asks the other Mac for `shown` of the display at `value`, or all of it at Fit, as a zoom comes to rest there.
  ///
  /// - Parameters:
  ///   - shown: What will show, as shares of the display; nil at Fit.
  ///   - value: The zoom it rests at.
  func ask(shown: CGRect?, value: CGFloat) {
    guard let display, shown != nil else {
      return
    }
    let share = min(value, 1)
    let pixels = CGSize(width: round(picture.shape.width * share), height: round(picture.shape.height * share))
    zooms.ask.ask(shown: shown, zoom: value, picture: pixels)
    let asked = zooms.ask.pixels
    let viewport = Viewport(
      display: display.id,
      width: UInt32(asked.width),
      height: UInt32(asked.height),
      region: zooms.ask.region
    )
    tell(viewport)
  }
}
