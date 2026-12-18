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
    if hintTimer == nil, let wait = zooms.hint.goes(after: now) {
      hintTimer = hintGoes(after: wait)
    }
  }

  // The one wait for the hint to go, however often the zoom moves meanwhile: once it is up, the hint goes, or, moved
  // since, it waits on for what is left.
  private func hintGoes(after wait: Duration) -> Task<Void, Never> {
    after(wait) { pane in
      pane.hintTimer = nil
      if let left = pane.zooms.hint.goes(after: pane.elapsed()) {
        pane.hintTimer = pane.hintGoes(after: left)
      } else {
        pane.zooms.hint.went()
        pane.hint.hide()
      }
    }
  }

  /// The map stands in the top trailing corner below the speaker while the picture shows past Fit, with the part that
  /// shows; it goes at Fit.
  func showMap() {
    let zoomed = (zooms.shown?.value ?? zooms.laidOut ?? .zero) > (fitValue ?? .infinity)
    let shows = ZoomMap.shows(zoomed: zoomed, typing: false)
    defer {
      dropStats(shows)
    }
    guard shows else {
      map.hide()
      return
    }
    let size = ZoomMap.size(picture.shape, look: .tokens)
    let area = CGRect(origin: .zero, size: bounds.size)
    let speaker = ZoomMap.speakerRoom(in: area, look: .tokens)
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
    zooms.handMoves = true
    let offset = ShownPart.offset(middle: middle, room: zoomRoom, picture: scroll.size)
    scrollPicture(to: scroll.offset(offset, room: zoomRoom))
  }

  /// A glide moves what shows as a hand does: the other Mac is asked as ``MoveAsk`` says, and for what shows once it
  /// stops, which the display it moved keeps. A glide that stops as another display shows, which stops it, moved the
  /// display before: nothing of it is asked or kept for the one shown now.
  ///
  /// - Parameter gliding: Whether it starts, or stops.
  func glided(_ gliding: Bool) {
    guard !gliding else {
      zooms.handMoves = true
      zooms.glides = display?.id
      return
    }
    let moved = zooms.glides
    zooms.glides = nil
    if let moved, moved == display?.id {
      viewRests()
    }
  }

  /// The view came to rest after the person moved it: the other Mac is asked for what shows, and the display keeps it.
  func viewRests() {
    zooms.handMoves = false
    zooms.moving.rests()
    reportViewport()
    keepShownZoom()
  }

  // The view scrolled, by hand or by the pane: while the person moves it, the other Mac is asked only where what shows
  // leaves what is drawn, once until it starts that part (``MoveAsk``); else for what shows, as ``RegionAsk`` says. A
  // scroll the clip view keeps as the picture is sized afresh asks nothing: it is told once scrolled where it rests.
  func viewMoved() {
    guard !laysOutFit else {
      return
    }
    placeStills()
    showMap()
    guard zooms.phase.isIdle, !resizes else {
      return
    }
    if zooms.handMoves {
      moveAsks()
    } else {
      reportViewport()
    }
  }

  // The view moves by hand and shows a part not yet at rest: it is only the part wanted, asked for where what shows
  // leaves both the pictures drawn now and the last picture of the whole display under them, or moving slowly, leaves
  // the pictures drawn now (``MoveAsk``).
  private func moveAsks() {
    guard let value = zooms.laidOut, let shown = shownPart?.rect else {
      return
    }
    let want = MoveAsk.Want(shown: shown, zoom: value, picture: wholePixels)
    let cover = MoveAsk.Cover(shown, drawn: placing.drawnShare, whole: placing.stills.cover.whole != nil)
    guard zooms.moving.moved(want, cover: cover, at: elapsed(), answer: zooms.askTime.answer),
      zooms.ask(shown: shown, zoom: value, picture: wholePixels, moving: true)
    else {
      return
    }
    zooms.moving.asked()
    tellAsked()
  }

  // Acts on the pane after `wait` on its clock, unless cancelled first or the pane is gone.
  func after(_ wait: Duration, then: @escaping @MainActor (PicturePane) -> Void) -> Task<Void, Never> {
    // Unstructured: a wait that acts only while the pane stands; whoever keeps it cancels it as what it serves goes.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      then(self)
    }
  }
}
