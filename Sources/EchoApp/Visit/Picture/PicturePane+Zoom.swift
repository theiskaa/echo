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

  /// At Fit, and while a zoom leaves it no larger than what shows, the picture is rounded itself, on the card's ground;
  /// larger, the scroll view it moves in is, on black. While the stage takes the screen, both stand on black.
  func roundCorners() {
    let room = zoomRoom
    let size = picture.frame.size
    let fits = laysOutFit || (size.width <= room.width && size.height <= room.height)
    picture.layer?.cornerRadius = fits ? corner : .zero
    picture.layer?.masksToBounds = fits
    scroller.layer?.cornerRadius = fits ? .zero : corner
    scroller.layer?.masksToBounds = !fits
    scroller.drawsBackground = takesScreen || !fits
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

  /// How the picture scrolls laid out at `value` in the room: its size on whole pixels, and the room either side while
  /// it is smaller than what shows, which keeps it in the middle.
  ///
  /// - Parameter value: The zoom.
  /// - Returns: The scroll; nil before a display shows.
  func scroll(at value: CGFloat) -> PictureScroll? {
    guard let actualSize else {
      return nil
    }
    let scale = picture.scale
    let pixels = scale.pixels(NSSize(width: actualSize.width * value, height: actualSize.height * value))
    let size = scale.points(NSSize(width: round(pixels.width), height: round(pixels.height)))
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
    hint.hide()
    map.hide()
  }

  /// Stops any pinch or settle under way where it shows.
  func stopZooming() {
    settleLink?.invalidate()
    settleLink = nil
    zooms.dropHold()
    zooms.phase = .idle
    zooms.pinch = nil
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
    tellZoom()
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
    let share = min(value, 1)
    let whole = CGSize(width: round(picture.shape.width * share), height: round(picture.shape.height * share))
    let fitted = PictureFit.frame(display: picture.shape, in: zoomRoom).size
    let fit = picture.scale.pixels(fitted)
    zooms.ask(shown: shown, zoom: value, picture: shown == nil ? fit : whole)
    return tellAsked()
  }
}
