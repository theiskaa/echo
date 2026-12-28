import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// What the scroll view shows of the picture, in points.
  var zoomRoom: CGSize {
    scroller.contentSize
  }

  /// The picture's size at 100%: one of the other Mac's pixels per pixel here.
  var actualSize: NSSize? {
    guard let display else {
      return nil
    }
    return picture.scale.points(NSSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight)))
  }

  /// At Fit, and while a zoom shows it no larger than what shows, the picture is rounded itself, on the card's
  /// ground; larger, the scroll view it moves in is, on black. While the stage takes the screen, both stand on black.
  func roundCorners() {
    let room = zoomRoom
    let size = shownSize
    let fits = (zooms.shown == nil && laysOutFit) || (size.width <= room.width && size.height <= room.height)
    let laidOut = picture.frame.width
    picture.roundCorners(fits ? corner : nil, scale: laidOut > 0 ? size.width / laidOut : 1)
    scroller.layer?.cornerRadius = fits ? .zero : corner
    scroller.layer?.masksToBounds = !fits
    let ground = takesScreen || !fits
    if scroller.drawsBackground != ground {
      scroller.drawsBackground = ground
    }
    scroller.backgroundColor = .black
  }

  /// Fit, in this Mac's pixels for each of the other Mac's: the picture's width at Fit over its width at 100%; nil
  /// before a display shows.
  var fitValue: CGFloat? {
    guard let actualSize, actualSize.width > 0 else {
      return nil
    }
    return PictureFit.frame(display: picture.shape, in: zoomRoom).width / actualSize.width
  }

  /// The zoom that shows now, in this Mac's pixels for each of the other Mac's: as a zoom under way shows it, else as
  /// laid out past Fit, else Fit.
  var shownValue: CGFloat? {
    zooms.shown?.value ?? zooms.laidOut ?? fitValue
  }

  /// The picture's size as it shows now, in points: as a zoom under way shows it, else as laid out.
  var shownSize: CGSize {
    zooms.shown?.size ?? picture.frame.size
  }

  /// The zoom the picture is on its way to: where a settle under way comes to rest, else what shows.
  var aimedValue: CGFloat? {
    guard let fit = fitValue else {
      return nil
    }
    if case .settling = zooms.phase {
      return aimedZoom.value(fit: fit)
    }
    return zooms.laidOut ?? fit
  }

  /// The zoom the picture is on its way to: where a settle under way comes to rest, past the edge of the picture
  /// showing where it is held there, else where it rests.
  var aimedZoom: PictureZoom {
    if case .settling = zooms.phase {
      return zooms.onward?.target ?? zooms.settlesTo
    }
    return zooms.zoom
  }

  /// Where the scroll view is scrolled to, or seems to be while a zoom under way shows the picture: the top left of
  /// what shows, in the picture's points from its own top left, less than zero where the picture stands in from the
  /// room's edge.
  var scrolledTo: CGPoint {
    if let shown = zooms.shown {
      return shown.offset
    }
    let shown = scroller.contentView.bounds
    return CGPoint(x: shown.minX, y: picture.frame.height - shown.maxY)
  }

  /// What of the display shows while the picture shows past Fit, or a zoom under way shows it; nil at Fit.
  var shownPart: ShownPart? {
    guard !laysOutFit || zooms.shown != nil else {
      return nil
    }
    return ShownPart(offset: scrolledTo, room: zoomRoom, picture: shownSize)
  }

  /// The pixels all of the display takes at the zoom laid out: never more than the display's own, as the other Mac
  /// never sends more.
  var wholePixels: CGSize {
    wholePixels(at: zooms.laidOut ?? 1)
  }

  /// The pixels all of the display takes laid out at `value`: never more than the display's own.
  ///
  /// - Parameter value: The zoom.
  /// - Returns: The pixels.
  func wholePixels(at value: CGFloat) -> CGSize {
    let shape = picture.shape
    let share = min(value, 1)
    return CGSize(width: round(shape.width * share), height: round(shape.height * share))
  }

  /// How the picture scrolls laid out at `value` in the room: its size on whole pixels, or as it is while a zoom under
  /// way shows it, and the room either side while it is smaller than what shows, which keeps it in the middle.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - whole: Whether its size is on whole pixels, as laid out.
  /// - Returns: The scroll; nil before a display shows.
  func scroll(at value: CGFloat, whole: Bool = true) -> PictureScroll? {
    guard let actualSize else {
      return nil
    }
    let scale = picture.scale
    let pixels = scale.pixels(NSSize(width: actualSize.width * value, height: actualSize.height * value))
    let size = scale.points(whole ? NSSize(width: round(pixels.width), height: round(pixels.height)) : pixels)
    let room = zoomRoom
    let margin = CGSize(
      width: max(.zero, (room.width - size.width) / 2),
      height: max(.zero, (room.height - size.height) / 2)
    )
    return PictureScroll(size: size, margin: margin)
  }

  /// Lays the picture out at `value`, scrolled as near `offset` as it lets, on whole pixels: what follows the picture,
  /// its corners, stills, map and hint, follows it, and a zoom showing it otherwise ends.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - offset: The top left of what shows, in the picture's points at that zoom.
  func place(at value: CGFloat, offset: CGPoint) {
    guard let scroll = scroll(at: value) else {
      return
    }
    let opens = laysOutFit
    showAsLaidOut()
    zooms.laidOut = value
    picture.isScrolling = true
    resizes = true
    picture.frame = NSRect(origin: .zero, size: scroll.size)
    resizes = false
    let factor = picture.scale.factor
    let shown = scroll.offset(offset, room: zoomRoom)
    scrollPicture(to: CGPoint(x: round(shown.x * factor) / factor, y: round(shown.y * factor) / factor))
    if opens {
      needsLayout = true
    }
    keepMiddle()
    roundCorners()
    placeStills()
    showMap()
  }

  /// Shows the picture at `value`, scrolled as near `offset` as it lets, as a pinch or a settle moves it: as a
  /// transform of it as laid out, so nothing is laid out, scrolled or drawn afresh, nor rounded to whole pixels, until
  /// it rests; its corners follow it.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - offset: The top left of what shows, in the picture's points at that zoom.
  func show(at value: CGFloat, offset: CGPoint) {
    guard let scroll = scroll(at: value, whole: false) else {
      return
    }
    let room = zoomRoom
    let shown = scroll.offset(offset, room: room)
    zooms.shown = (value, shown, scroll.size)
    picture.shown = ZoomTransform.transform(
      laidOut: picture.frame.size,
      scrolled: scroller.contentView.bounds.origin,
      room: room,
      size: scroll.size,
      offset: shown
    )
    keepMiddle()
    roundCorners()
  }

  /// Keeps the middle of what shows, as it is moved by hand or by a zoom, for a room that changes size under it.
  func keepMiddle() {
    zooms.middle = shownPart?.middle ?? zooms.middle
  }

  /// The picture shows as laid out again, as a zoom that showed it otherwise ends.
  func showAsLaidOut() {
    zooms.shown = nil
    picture.shown = .identity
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
    zooms.zoom = PictureZoom(value, fit: fit)
  }

  /// The zoom rests at `value` with `middle` in the middle of what shows.
  ///
  /// - Parameters:
  ///   - value: The zoom.
  ///   - middle: The middle, as shares of the display.
  ///   - fit: The room's Fit.
  func lay(at value: CGFloat, middle: CGPoint, fit: CGFloat) {
    let zoom = PictureZoom(value, fit: fit)
    guard zoom != .fit, let scroll = scroll(at: zoom.value(fit: fit)) else {
      zooms.toFit()
      return
    }
    place(at: zoom.value(fit: fit), offset: ShownPart.offset(middle: middle, room: zoomRoom, picture: scroll.size))
    zooms.zoom = zoom
    // As asked, not as laid out on whole pixels, whose rounding would add up as the window is dragged to a new size.
    zooms.middle = middle
  }

  /// Whether the zoom rests at 100% though Fit is larger, as Actual Size lays it out for a display smaller than the
  /// room: a choice of its own, which Fit, the zoom it counts as, would undo.
  var restsAtActualUnderFit: Bool {
    guard zooms.zoom == .fit, zooms.phase.isIdle, let value = zooms.laidOut else {
      return false
    }
    return ZoomHint.isActual(value)
  }

  /// Lays the zoom out again where the room or this Mac's screen changed under it, keeping the middle of what shows;
  /// 100% under Fit stays at 100% while Fit is still larger.
  func relayZoom() {
    guard let fit = fitValue, let value = zooms.laidOut else {
      return
    }
    if restsAtActualUnderFit, value <= fit {
      lay(at: value, topLeft: .zero)
    } else {
      lay(at: value, middle: zooms.middle, fit: fit)
    }
    if laysOutFit {
      picture.isScrolling = false
    }
  }

  /// Follows the picture's pinches and scrolls that zoom, the map's clicks and drags, and the scroll view's moves.
  func followZoom() {
    picture.onPinch = { [weak self] event in
      self?.pinched(event)
    }
    picture.onScrollZoom = { [weak self] event in
      self?.scrollZoomed(event)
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
    let clip = scroller.contentView as? CenteringClipView
    clip?.moved = { [weak self] in
      self?.viewMoved()
    }
  }

  /// A visit begins: no zoom, no pinch or settle, map or hint, nothing asked of a part.
  func zoomStartsOver() {
    stopZooming()
    zooms = PaneZooming()
    hintTimer?.cancel()
    hintTimer = nil
    hint.hide()
    map.hide()
  }

  /// Stops any pinch or settle under way where it shows, laid out there.
  func stopZooming() {
    settleLink?.invalidate()
    settleLink = nil
    zooms.dropHold()
    zooms.pinchPauseEnds()
    zooms.phase = .idle
    zooms.pinch = nil
    if let shown = zooms.shown {
      place(at: shown.value, offset: shown.offset)
    }
    // The parts of the picture come to whole pixels at the next layout.
    picture.needsLayout = true
  }

  /// Another display shows: what was asked of the one before goes, and its map with it until the new display's zoom
  /// shows one.
  func otherDisplay() {
    stopZooming()
    zooms.forgetAsk()
    zooms.moving = MoveAsk()
    zooms.handMoves = false
    map.hide()
    dropStats(false)
  }

  /// Takes the zoom kept for `display`, or Fit where none is: it opens about the middle it was left at.
  ///
  /// - Parameter display: The display.
  func takeKeptZoom(of display: DisplayInfo) {
    let kept = events.keptZoom(display.id)
    zooms.toFit()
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

  /// The visit is told where the zoom stands, or where a settle under way is going, if that changed since it was last
  /// told: its controls show the choice a settle makes from the moment it sets off, and nothing the visit does
  /// meanwhile takes it for the zoom it set off from.
  func tellZoom() {
    guard let fit = fitValue else {
      return
    }
    var standing = ZoomStanding(aimedZoom, fit: fit)
    if restsAtActualUnderFit {
      standing.scale = .actual
    }
    guard standing != zooms.told else {
      return
    }
    zooms.told = standing
    events.zoomed(standing)
  }

  /// What shows of the picture changed size under a zoom past Fit, as the window was resized or entered full screen:
  /// the zoom is laid out again about the middle of what shows, and the map and hint stand in the new room.
  func zoomRoomChanged() {
    let room = zoomRoom
    guard room != zooms.room else {
      return
    }
    zooms.room = room
    if !zooms.phase.isIdle {
      zoomUnderWayMoved()
    } else if !laysOutFit {
      relayZoom()
    }
    showMap()
    tellZoom()
  }

  /// Keeps the zoom for the display shown, about the middle of what shows, or forgets it at Fit.
  func keepShownZoom() {
    guard let display else {
      return
    }
    let kept = zooms.laidOut.map { KeptZoom(zoom: $0, middle: shownPart?.middle ?? PaneZooming.centre) }
    events.keepZoom(display.id, kept)
  }

  /// The stills stand where they show in the picture as laid out now.
  func placeStills() {
    placing.place()
  }

  /// Asks the other Mac for `shown` of the display at `value`, or all of it at Fit, as a zoom is let go to rest there,
  /// so its picture is on its way while the zoom settles: at Fit at the pixels Fit lays the picture out at.
  ///
  /// - Parameters:
  ///   - shown: What will show, as shares of the display; nil at Fit.
  ///   - value: The zoom it rests at.
  /// - Returns: Whether the other Mac was told now.
  @discardableResult
  func ask(shown: CGRect?, value: CGFloat) -> Bool {
    let fitted = PictureFit.frame(display: picture.shape, in: zoomRoom).size
    let fit = picture.scale.pixels(fitted)
    zooms.ask(shown: shown, zoom: value, picture: shown == nil ? fit : wholePixels(at: value))
    return tellAsked()
  }
}
