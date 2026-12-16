import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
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
  func mapClicked() {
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

  // The view scrolled, by hand or by the pane.
  func viewMoved() {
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
}
