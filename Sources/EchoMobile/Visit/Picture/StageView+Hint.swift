#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  extension StageView {
    /// The view moved, to the picture's view at `scale` as if scrolled to `offset`: the map in the corner follows it
    /// while zoomed past Fit (``ZoomMap``), and the zoom hint says the zoom while the person moves it by hand
    /// (``ZoomHint``), and goes a moment after the last move.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What moved it.
    func hintFollows(scale: CGFloat, offset: CGPoint, by mover: ZoomHint.Mover) {
      mapFollows(scale: scale, offset: offset)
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
    /// `offset`, standing in the top trailing corner of what shows of the picture, or beside the rail in its top
    /// corner by the rail, while zoomed past Fit and Echo's keyboard is down, or the person asked for it back;
    /// otherwise it goes. While the keyboard is up, Show Map stands in its place, and Back to Last Click beside it, or
    /// beside the map, toward the picture's middle.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    func mapFollows(scale: CGFloat, offset: CGPoint) {
      guard let pane, let fit = pane.fit, let points = pane.points, points.width > 0, let display = pane.shape
      else {
        map.hide()
        mapButtons.hide()
        return
      }
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * scale, height: size.height * scale)
      let zoomed = ZoomHint.pastFit(picture.width / points.width, fit: fit)
      let shown = shownFrame(scale: scale, offset: offset, in: scroller.frame)
        .intersection(uncovered)
      let showsMap = ZoomMap.shows(zoomed: zoomed, typing: pane.keyboardUp, asked: pane.mapAsked)
      let offersMap = ZoomMap.offers(zoomed: zoomed, typing: pane.keyboardUp, asked: pane.mapAsked)
      let offersBack = ZoomMap.offersBack(zoomed: zoomed, typing: pane.keyboardUp, clicked: pane.input.lastClick != nil)
      let mapWidth = ZoomMap.size(display).width
      let byRail = pane.room?.rail == .leading
      var corner = CGPoint(
        x: byRail ? shown.minX + ZoomHintLook.mapInset + mapWidth : shown.maxX - ZoomHintLook.mapInset,
        y: shown.minY + ZoomHintLook.mapInset
      )
      let beside = showsMap ? mapWidth + ZoomHintLook.mapInset : .zero
      let count = CGFloat([offersMap, offersBack].filter { $0 }.count)
      let buttons = count * ZoomHintLook.button + max(.zero, count - 1) * ZoomHintLook.mapInset
      let trailing = byRail ? corner.x - mapWidth + beside + buttons : corner.x - beside
      // The speaker stands in the card's top trailing corner: what would reach under it stands below it instead.
      let speaker = Self.speaker(in: scroller.frame)
      let reach = byRail && count > 0 ? max(corner.x, trailing) : corner.x
      if reach > speaker.minX, corner.y < speaker.maxY {
        corner.y = speaker.maxY
      }
      if offersMap || offersBack {
        mapButtons.show(map: offersMap, back: offersBack, corner: CGPoint(x: trailing, y: corner.y))
      } else {
        mapButtons.hide()
      }
      guard showsMap else {
        map.hide()
        return
      }
      let part = ShownPart(offset: CGPoint(x: offset.x, y: offset.y + coverTop), room: uncovered.size, picture: picture)
      map.show(part.rect, display: display, corner: corner, reduceMotion: marks.reduceMotion)
    }

    // Where the speaker stands on the card, with the room kept around it.
    private static func speaker(in card: CGRect) -> CGRect {
      CGRect(
        x: card.maxX - ViewerLayout.soundInset - ViewerLayout.soundButton,
        y: card.minY + ViewerLayout.soundInset,
        width: ViewerLayout.soundButton,
        height: ViewerLayout.soundButton
      )
      .insetBy(dx: -ZoomHintLook.mapInset, dy: -ZoomHintLook.mapInset)
    }

    /// The map and its buttons follow what shows now, as the keyboard came or went or the person asked for the map.
    func refreshMap() {
      guard zooming.isIdle else {
        return
      }
      mapFollows(scale: 1, offset: scroller.contentOffset)
    }

    /// Back to Last Click: the zoomed view moves to have the place the person last clicked in its middle, and nothing
    /// else moves, no pointer, no button, so nothing goes to the Mac; not while a zoom or a drag moves the view.
    func backToClick() {
      guard zooming.isIdle, !scroller.isDragging, let layout, !layout.fits, let click = pane?.input.lastClick else {
        return
      }
      let room = uncovered.size
      let offset = layout.offset(ShownPart.offset(middle: click, room: room, picture: layout.size), room: room)
      guard offset != scroller.contentOffset else {
        return
      }
      stopFollowing()
      pane?.movedByHand(to: nil)
      scroll(to: offset, by: .hand)
      rests(at: offset)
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
