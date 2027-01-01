#if os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI
  import UIKit

  extension StageView {
    /// What a finger on the zoom hint, on the map and on the map's buttons does.
    func addHints() {
      hint.tapped = { [weak self] in
        self?.zoom(to: .fit)
      }
      map.tapped = { [weak self] in
        self?.zoom(to: .fit)
      }
      map.dragged = { [weak self] place in
        guard let self, let shown = pane?.zoom, !jump(to: place) else {
          return
        }
        zoom(to: shown, middle: place)
      }
      map.lifted = { [weak self] in
        guard let self else {
          return
        }
        rests(at: scroller.contentOffset)
      }
      mapButtons.showMap = { [weak self] in
        self?.pane?.mapAsked = true
        self?.refreshMap()
      }
      mapButtons.backToClick = { [weak self] in
        self?.backToClick()
      }
    }

    /// The view moved, to the picture's view at `scale` as if scrolled to `offset`: the map in the corner shows it
    /// while zoomed past Fit and the person moves it by hand (``ZoomMap``), and the zoom hint says the zoom while the
    /// person moves it by hand (``ZoomHint``), but in full screen, where the map says it alone; each goes a moment
    /// after the last move, and the map at once as a pinch shows the picture smaller than the glass, as it would lie
    /// across its edge.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What moved it.
    func hintFollows(scale: CGFloat, offset: CGPoint, by mover: ZoomHint.Mover) {
      if zooming.isSmaller {
        mapRule.went()
      } else {
        mapStays(by: mover)
      }
      mapFollows(scale: scale, offset: offset)
      guard !fills else {
        hint.hide()
        return
      }
      guard let pane, let fit = pane.fit, let points = pane.points, points.width > 0,
        let chrome = pane.chrome
      else {
        return
      }
      guard hintRule.moved(by: mover, at: pane.elapsed()) else {
        return
      }
      let value = canvas.bounds.width * scale / points.width
      hint.show(
        ZoomHint.figure(value, fit: fit, fitName: chrome.fit, actualName: MobileWords.actualSize),
        in: uncovered,
        reduceMotion: marks.reduceMotion
      )
      waitToHideHint()
    }

    /// The map in the corner shows what of the display shows with the picture's view at `scale` as if scrolled to
    /// `offset`, standing in the top trailing corner of what shows of the picture, or between the rails in its top
    /// corner by the keys' rail, while zoomed past Fit and the person moves the view, or drags in the map, with Echo's
    /// keyboard down, or asked for it back with it up; otherwise it goes. While the keyboard is up, Show Map and Back
    /// to Last Click stand on the pad under the picture, clear of the stats there, from when the keyboard and the pad
    /// on it rest; where no pad has the room, Show Map stands in the map's corner and Back to Last Click beside the
    /// map's place, toward the picture's middle. Between the rails they stand under the speaker where they would reach
    /// it.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    func mapFollows(scale: CGFloat, offset: CGPoint) {
      guard !fills else {
        mapButtons.hide()
        mapOnGlass(scale: scale, offset: offset)
        return
      }
      guard let pane, let fit = pane.fit, let points = pane.points, points.width > 0, let display = pane.shape else {
        map.hide()
        mapButtons.hide()
        return
      }
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * scale, height: size.height * scale)
      let zoomed = ZoomHint.pastFit(picture.width / points.width, fit: fit)
      let shown = shownFrame(scale: scale, offset: offset, in: scroller.frame)
        .intersection(uncovered)
      let typing = pane.keyboardUp
      let showsMap = ZoomMap.shows(
        zoomed: zoomed,
        typing: typing,
        asked: pane.mapAsked,
        moving: mapRule.shows(at: pane.elapsed())
      )
      let offersMap = ZoomMap.offers(zoomed: zoomed, typing: typing, asked: pane.mapAsked)
      let offersBack = ZoomMap.offersBack(zoomed: zoomed, typing: typing, clicked: pane.input.lastClick != nil)
      let mapWidth = ZoomMap.size(display, look: .tokens).width
      let byRail = pane.room?.rail == .leading
      var corner = CGPoint(
        x: byRail ? shown.minX + ZoomHintLook.mapInset + mapWidth : shown.maxX - ZoomHintLook.mapInset,
        y: shown.minY + ZoomHintLook.mapInset
      )
      // Between the rails the speaker and the way into full screen stand in the card's top trailing corner.
      if let room = pane.room, room.rail != nil, !room.fills {
        let button = offersMap || offersBack ? ZoomHintLook.mapInset + ZoomHintLook.button : .zero
        corner = ZoomMap.corner(
          corner,
          reach: byRail ? corner.x + button : corner.x,
          clearOf: ZoomMap.speakerRoom(in: scroller.frame, look: .tokens)
        )
      }
      if offersMap || offersBack {
        let onPad = padButtons(at: picture.width / points.width)
        let width = mapWidth + ZoomHintLook.mapInset + ZoomHintLook.button
        let onPicture = CGRect(
          x: byRail ? corner.x - mapWidth : corner.x - width,
          y: corner.y,
          width: width,
          height: ZoomHintLook.button
        )
        mapButtons.show(
          map: offersMap,
          back: offersBack,
          in: onPad ?? onPicture,
          mapLeads: onPad == nil ? byRail : pane.events.padPlaces().leftHanded,
          onPad: onPad != nil,
          glides: zooming.isIdle && !marks.reduceMotion,
          after: pane.keyboardSettles
        )
      } else {
        mapButtons.hide()
      }
      guard showsMap else {
        map.hide()
        return
      }
      let part = shownPart(scale: scale, offset: offset)
      map.show(part.rect, display: display, corner: corner, reduceMotion: marks.reduceMotion)
    }

    /// The view moved, so the map stays a moment from now, where that move shows it. Full screen begins as if the
    /// person just moved the view: once the page has laid out, the map says which part of the Mac's screen fills the
    /// glass.
    ///
    /// - Parameter mover: What moved the view.
    func mapStays(by mover: ZoomHint.Mover = .hand) {
      if let pane, mapRule.moved(by: mover, at: pane.elapsed()) {
        waitToHideMap()
      }
    }

    // In full screen the map stands in the middle of the glass's top, clear of the camera and of what the sides bring,
    // while the person moves a picture some of which is past the glass, and not with Echo's keyboard up.
    private func mapOnGlass(scale: CGFloat, offset: CGPoint) {
      let part = shownPart(scale: scale, offset: offset)
      guard let pane, let display = pane.shape, !pane.keyboardUp, mapRule.shows(at: pane.elapsed()), !part.isWhole
      else {
        map.hide()
        return
      }
      let corner = CGPoint(
        x: uncovered.midX + ZoomMap.size(display, look: .tokens).width / 2,
        y: uncovered.minY + (window?.safeAreaInsets.top ?? .zero) + ZoomHintLook.mapInset
      )
      map.show(part.rect, display: display, corner: corner, reduceMotion: marks.reduceMotion)
    }

    // What of the display shows with the picture's view at `scale` as if scrolled to `offset`.
    private func shownPart(scale: CGFloat, offset: CGPoint) -> ShownPart {
      let size = canvas.bounds.size
      return shownPart(of: CGSize(width: size.width * scale, height: size.height * scale), at: offset)
    }

    // Where the map's buttons stand on the pad under the picture at a zoom, a pinch's own while one moves it; nil where
    // no pad stands under it, or it is too short.
    private func padButtons(at zoom: CGFloat) -> CGRect? {
      guard let pane, let pad = pane.padSplit(at: zoom)?.pad else {
        return nil
      }
      let textSize = DynamicTypeSize(traitCollection.preferredContentSizeCategory) ?? .large
      return padPlaces(pad)
        .buttons(StageMapButtons.pair, on: pad, stats: pane.chrome?.padStats != nil, at: textSize)
    }

    /// The map and its buttons follow what shows now, as the keyboard came or went, the person asked for the map, or
    /// they stopped moving the view.
    func refreshMap() {
      guard zooming.isIdle else {
        return
      }
      mapFollows(scale: 1, offset: scroller.contentOffset)
    }

    /// Back to Last Click: the zoomed view moves to have the place the person last clicked in its middle, and nothing
    /// else moves, no pointer, no button, so nothing goes to the Mac; not while a zoom or a drag moves the view.
    ///
    /// - Returns: Whether the view moved.
    @discardableResult
    func backToClick() -> Bool {
      guard zooming.isIdle, !scroller.isDragging, let layout, !layout.fits, let click = pane?.input.lastClick else {
        return false
      }
      let offset = offset(about: click, in: layout)
      guard offset != scroller.contentOffset else {
        return false
      }
      stopFollowing()
      pane?.movedByHand(to: nil)
      scroll(to: offset, by: .hand)
      rests(at: offset)
      return true
    }

    // One wait at a time for the map to go, on the pane's clock, waiting on while moves by hand go on or a finger holds
    // the map.
    private func waitToHideMap() {
      guard mapTimer == nil, let pane, let wait = mapRule.goes(after: pane.elapsed()) else {
        return
      }
      mapTimer = pane.after(wait) { [weak self] _ in
        self?.mapWaited()
      }
    }

    /// The map's wait is over: it goes, unless the view moved since or a finger holds the map, when it waits on.
    func mapWaited() {
      mapTimer = nil
      guard let pane else {
        return
      }
      let holds = map.dragging && mapRule.moved(by: .hand, at: pane.elapsed())
      guard !holds, !mapRule.shows(at: pane.elapsed()) else {
        waitToHideMap()
        return
      }
      mapRule.went()
      refreshMap()
    }

    // One wait at a time for the hint to go, on the pane's clock, waiting on while moves by hand go on.
    private func waitToHideHint() {
      guard hintTimer == nil, let pane, let wait = hintRule.goes(after: pane.elapsed()) else {
        return
      }
      hintTimer = pane.after(wait) { [weak self] pane in
        guard let self else {
          return
        }
        hintTimer = nil
        guard !hintRule.shows(at: pane.elapsed()) else {
          waitToHideHint()
          return
        }
        hintRule.went()
        hint.hide()
      }
    }
  }
#endif
