import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The picture's zoom: Fit and the zooms past it, where the picture stands at each, what the Mac is asked for as a
/// zoom or a pan comes to rest, and the zoom kept for each display.
extension StagePane {
  /// The picture's Fit as a zoom, in screen points for each of the Mac's points, in the room it fits at Fit; nil until
  /// the room and the display's points are known.
  var fit: CGFloat? {
    guard let room, let points, points.width > 0 else {
      return nil
    }
    let frame = room.fitted(display: points)
    return frame.width > 0 ? frame.width / points.width : nil
  }

  /// A zoom as the room lets it stand: where the picture fills the room there is no Fit, and the least is what covers
  /// all of it; as it is anywhere else.
  ///
  /// - Parameter zoom: The zoom asked.
  /// - Returns: The zoom.
  func allowed(_ zoom: PictureZoom) -> PictureZoom {
    guard room?.fills == true, let fit else {
      return zoom
    }
    return .zoomed(zoom.value(fit: fit))
  }

  /// Whether the picture fills the room and is no larger than that takes, which it goes on doing as the room changes,
  /// and which leaves nothing to keep: also a hair larger, as a finger catches it settling there.
  var restsFilling: Bool {
    guard room?.fills == true, let fit else {
      return false
    }
    return !ZoomHint.pastFit(zoom.value(fit: fit), fit: fit)
  }

  /// Whether the picture stays at the room's top while shorter than it past Fit too: where a pad has its place under it
  /// at Fit, drawn or not, so a zoom begins and ends where the picture stands at Fit.
  var zoomsFromTop: Bool {
    room?.deckAtFit(display: shape ?? .zero) != nil
  }

  /// Where the picture's view will stand on the stage at a zoom, and how much of it shows uncovered: past Fit, all the
  /// room above the keys row or a fold, or above the trackpad where it stays (``padSplit(at:)``), less what a keyboard
  /// covers of its foot, so all that shows with none up can be touched; at Fit, where the room stands the picture
  /// (``PictureRoom/fitted(display:)``). Nil until the room and the display's shape are known.
  ///
  /// - Parameter zoom: The zoom.
  /// - Returns: The frame, and the size of what shows.
  func stands(at zoom: PictureZoom) -> (frame: CGRect, shown: CGSize)? {
    stands(at: zoom, in: room)
  }

  /// As ``stands(at:)`` says, in a room of the pane's own shape.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - room: The room.
  /// - Returns: The frame, and the size of what shows.
  func stands(at zoom: PictureZoom, in room: PictureRoom?) -> (frame: CGRect, shown: CGSize)? {
    guard let room, let shape else {
      return nil
    }
    guard zoom != .fit else {
      let frame = room.fitted(display: shape)
      return (frame, frame.size)
    }
    let split = padSplit(at: zoom.value(fit: fit ?? .zero), in: room)
    let frame = split?.picture ?? CGRect(origin: .zero, size: room.screen)
    let covered = room.cover.map { max(.zero, frame.maxY - $0) } ?? .zero
    return (frame, CGSize(width: frame.width, height: max(.zero, frame.height - covered)))
  }

  /// Where the picture stands on the stage now, at the zoom it has, as the window stands its card there: at Fit risen
  /// clear of a keyboard. Nil until the room and the display's shape are known.
  var standsNow: CGRect? {
    guard let frame = stands(at: zoom)?.frame else {
      return nil
    }
    return zoom == .fit ? frame.offsetBy(dx: .zero, dy: -lift) : frame
  }

  /// The zoom's size past Fit, in screen points for each of the Mac's points; nil at Fit.
  var zoomed: CGFloat? {
    zoom == .fit ? nil : zoom.value(fit: fit ?? .zero)
  }

  /// The zoom the stage lays the picture out at, as ``zoomed``, but where the picture fills the glass and the device
  /// turns: the stage takes its new size in the turn's own animation, before the window has measured the room so, and
  /// a picture at the size that filled it before would leave bands as it turns. It fills the glass as turned at once
  /// then.
  ///
  /// - Parameter stage: The stage's size.
  /// - Returns: The zoom; nil at Fit.
  func zoomed(on stage: CGSize) -> CGFloat? {
    guard var turned = room, turned.fills, let points, points.width > 0,
      (stage.width > stage.height) != (turned.whole.width > turned.whole.height)
    else {
      return zoomed
    }
    turned.whole = stage
    let fill = turned.fitted(display: points).width / points.width
    return restsFilling ? fill : zoomed.map { max($0, fill) }
  }

  /// How tall the picture is on the stage while zoomed past Fit, in points: the display's height at the zoom; nil at
  /// Fit, or until the display's size is known.
  var shownHeight: CGFloat? {
    zoomed.flatMap { zoom in points.map { $0.height * zoom } }
  }

  /// Zooms a step in or out (``PictureZoom/step(from:fit:in:)``), on the settle spring where a stage shows the picture,
  /// about what it zooms such a step about.
  ///
  /// - Parameter zoomingIn: Whether in, else out.
  /// - Returns: Whether the zoom is known, so a step could be taken.
  @discardableResult
  func step(in zoomingIn: Bool) -> Bool {
    guard let fit else {
      return false
    }
    let zoom = allowed(PictureZoom.step(from: zoomed ?? fit, fit: fit, in: zoomingIn))
    if zoom != self.zoom {
      self.zoom(to: zoom, middle: middle ?? Self.centre, by: .hand)
    }
    return true
  }

  /// Where the zoom stands, as the visit is told it: Fit, 100%, or between, so neither of the two shows chosen.
  var zoomStanding: ZoomStanding {
    ZoomStanding(zoom, fit: fit ?? .zero)
  }

  /// Zooms the picture as no finger does. The stage zooms it on its settle spring and tells the zoom as it settles;
  /// while fingers hold the stage's zoom it is theirs, and the one asked is let go; with no stage the pane takes it at
  /// once.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - anchor: What the stage brings to the middle of what shows, as shares of the display; nil to zoom about what
  ///     shows there now.
  ///   - middle: The middle of what shows there with no stage, as shares of the display.
  ///   - mover: What zooms it, for the zoom hint.
  /// - Returns: What the stage did.
  @discardableResult
  func zoom(
    to zoom: PictureZoom,
    about anchor: CGPoint? = nil,
    middle: CGPoint?,
    by mover: ZoomHint.Mover
  ) -> StageZoomAnswer {
    let answer = stage.zoom(zoom, anchor, mover)
    if answer == .noStage {
      zoomed(to: zoom, middle: middle)
    }
    return answer
  }

  /// A finger panning the picture moved: once it rests for ``Motion/fingerRest``, the stage is told. A move only notes
  /// when it was; one wait is under way at a time, so no move of a pan starts one of its own.
  func panMoved() {
    lastMove = elapsed()
    if restTimer == nil {
      waitForRest(Motion.fingerRest)
    }
  }

  /// What of the display the stage shows, or will once it comes to rest, as a pan's coast or a zoom's settle is let
  /// go, a finger rests or lifts, or a glide ends: the Mac is asked for it, as ``RegionAsk`` says, and any move of the
  /// view under way ends.
  ///
  /// - Parameters:
  ///   - part: The part, as shares of the display; nil at Fit.
  ///   - pixels: The pixels all of the display takes at that zoom.
  ///   - zoom: The zoom's size; nil at Fit.
  ///   - heading: Which way the view is pushed or glides, across and down, by sign; none for none.
  func shows(_ part: CGRect?, pixels: CGSize, zoom: CGFloat?, heading: CGPoint = .zero) {
    moving.rests()
    if ask.ask(shown: part, zoom: zoom ?? .zero, picture: pixels, heading: heading) {
      tell(next())
    }
  }

  /// The view moves and shows `part` now, or is on its way there, by a drag in the map, fingers, the pointer's push or
  /// glide, or the caret followed, and hasn't come to rest: it is only the part wanted, and the Mac is asked for it
  /// only where what shows leaves what is drawn, or, moving slowly, what is drawn live, once until the Mac starts it
  /// (``MoveAsk``). The rest asks for where the view ends (``shows(_:pixels:zoom:heading:)``).
  ///
  /// - Parameters:
  ///   - part: The part, as shares of the display.
  ///   - pixels: The pixels all of the display takes at that zoom.
  ///   - zoom: The zoom's size.
  ///   - heading: Which way the view moves, across and down, by sign; none for none.
  ///   - live: What must show in the pictures drawn now, as the caret typed at, as shares of the display; nil for
  ///     nothing.
  func moves(_ part: CGRect, pixels: CGSize, zoom: CGFloat, heading: CGPoint, live: CGRect? = nil) {
    let drawn = pictures == nil ? nil : PictureParts.share(region)
    let cover = MoveAsk.Cover(part, drawn: drawn, whole: stills.cover.whole != nil, live: live)
    guard moving.moved(part, cover: cover, at: elapsed(), answer: askTime.answer) else {
      return
    }
    if ask.ask(shown: part, zoom: zoom, picture: pixels, heading: heading, moving: true, leaving: true) {
      moving.asked()
      tell(next())
    }
  }

  /// A pinch begins: it may ask ahead once again.
  func pinchBegins() {
    pinchAsk = PinchAsk()
    pinchEnds()
  }

  /// The pinch under way stops waiting to count as paused: it asked already, was let go, or stopped.
  func pinchEnds() {
    pinchPause?.cancel()
    pinchPause = nil
  }

  /// A step of the pinch under way, which shows `zoom` now: where it moves slowly, or holds still a moment, over a
  /// picture clearly coarser than it shows, the Mac is asked once for what will show at the zoom it reaches as the
  /// answer comes, so detail comes before the fingers lift (``PinchAsk``), and then nothing more is read or waited for.
  /// Where it rests asks afresh as it settles.
  ///
  /// - Parameters:
  ///   - zoom: The zoom it shows.
  ///   - ahead: What shows at a zoom the pinch reaches from where it holds, and the pixels all of the display takes
  ///     there; nil once no pinch is under way.
  func pinched(to zoom: CGFloat, ahead: @escaping @MainActor (CGFloat) -> (part: CGRect, pixels: CGSize)?) {
    guard !pinchAsk.asked else {
      return
    }
    pinchAsk.moved(to: zoom, at: elapsed())
    pinchPause?.cancel()
    pinchPause = after(PinchAsk.pause) { pane in
      pane.askAhead(at: zoom, ahead: ahead)
    }
    askAhead(at: zoom, ahead: ahead)
  }

  // Asks for what the pinch under way, at `zoom` now, will show, if it asks now.
  private func askAhead(at zoom: CGFloat, ahead: @MainActor (CGFloat) -> (part: CGRect, pixels: CGSize)?) {
    guard !pinchAsk.asked, let shown = ahead(zoom),
      let value = pinchAsk.due(at: elapsed(), magnified: ask.magnified(shown.pixels), answer: askTime.answer)
    else {
      return
    }
    pinchEnds()
    guard let wanted = ahead(value) else {
      return
    }
    if ask.ask(shown: wanted.part, zoom: value, picture: wanted.pixels, leaving: true) {
      tell(next())
    }
  }

  /// Fit, or 100%, as the person or the visit asks, on the settle spring where a stage shows the picture: Fit, and
  /// 100% from Fit, about the middle of what shows; a zoom already past Fit stays as it is. There, and while fingers
  /// hold the stage's zoom, the scale asked is let go, and the visit, which took it already, is told where the zoom
  /// stands, so the two agree.
  ///
  /// - Parameter scale: Which.
  func show(scale: ViewerScale) {
    if scale == self.scale || ask(scale) == .held {
      events.zoomed(zoomStanding)
    }
  }

  /// The person asks for Fit or 100%, from the bar, a menu or its key: the picture zooms there from any zoom, on the
  /// settle spring where a stage shows the picture.
  ///
  /// - Parameter scale: Which.
  /// - Returns: What the stage said to it; nil where the picture is there already.
  @discardableResult
  func ask(_ scale: ViewerScale) -> StageZoomAnswer? {
    let zoom = allowed(scale == .fit ? .fit : .zoomed(1))
    guard zoom != self.zoom else {
      return nil
    }
    return self.zoom(to: zoom, middle: scale == .fit ? nil : place ?? Self.centre, by: .hand)
  }

  // Waits `wait` for a panning finger to rest: told once it has rested for ``Motion/fingerRest`` since it last moved,
  // and waiting on for the rest of that otherwise. The wait ends with the pane.
  private func waitForRest(_ wait: Duration) {
    restTimer = after(wait) { pane in
      let still = pane.elapsed() - pane.lastMove
      guard still >= Motion.fingerRest else {
        pane.waitForRest(Motion.fingerRest - still)
        return
      }
      pane.restTimer = nil
      pane.stage.rested()
    }
  }

  // Keeps the zoom for the display shown, or forgets it at Fit and where the picture only fills the room; a window's
  // leaves the one kept as it is. While a zoom to type holds, the person's own is the one from before it.
  func keep() {
    guard let display = zoomDisplay, !windowAim.holdsZoom else {
      return
    }
    let before = typingZoom.moved ? nil : typingZoom.before
    let (zoom, middle) = before ?? (zoom, middle)
    let isFit = zoom == .fit || before == nil && restsFilling
    let kept = isFit ? nil : KeptZoom(zoom: zoom.value(fit: fit ?? .zero), middle: middle ?? Self.centre)
    events.keepZoom(display, kept)
  }
}
