#if os(iOS)
  import UIKit

  extension StageView {
    /// The view moved, to the picture's view at `scale` as if scrolled to `offset`: the zoom hint says the zoom and the
    /// part that shows while the person moves it by hand (``ZoomHint``), and goes a moment after the last move.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What moved it.
    func hintFollows(scale: CGFloat, offset: CGPoint, by mover: ZoomHint.Mover) {
      guard let pane, let fit = pane.fit, let points = pane.points, points.width > 0,
        let display = pane.shape, let fitName = pane.chrome?.fit
      else {
        return
      }
      guard hintRule.moved(by: mover, at: pane.elapsed()) else {
        return
      }
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * scale, height: size.height * scale)
      let value = picture.width / points.width
      let zoomed = ZoomHint.pastFit(value, fit: fit)
      let part = ShownPart(offset: CGPoint(x: offset.x, y: offset.y + coverTop), room: uncovered.size, picture: picture)
      hint.show(
        ZoomHint.figure(value, fit: fit, fitName: fitName),
        shown: zoomed ? part.rect : nil,
        display: display,
        in: uncovered,
        reduceMotion: marks.reduceMotion
      )
      waitToHideHint()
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
