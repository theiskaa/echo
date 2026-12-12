#if os(iOS)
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
    /// `offset`, standing in the top trailing corner of what shows of the picture, while zoomed past Fit and Echo's
    /// keyboard is down; otherwise it goes.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    func mapFollows(scale: CGFloat, offset: CGPoint) {
      guard let pane, let fit = pane.fit, let points = pane.points, points.width > 0, let display = pane.shape
      else {
        map.hide()
        return
      }
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * scale, height: size.height * scale)
      let zoomed = ZoomHint.pastFit(picture.width / points.width, fit: fit)
      guard ZoomMap.shows(zoomed: zoomed, typing: pane.keyboardUp) else {
        map.hide()
        return
      }
      let part = ShownPart(offset: CGPoint(x: offset.x, y: offset.y + coverTop), room: uncovered.size, picture: picture)
      let shown = shownFrame(scale: scale, offset: offset, in: scroller.frame)
        .intersection(uncovered)
      map.show(
        part.rect,
        display: display,
        corner: CGPoint(x: shown.maxX - ZoomHintLook.mapInset, y: shown.minY + ZoomHintLook.mapInset),
        reduceMotion: marks.reduceMotion
      )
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
