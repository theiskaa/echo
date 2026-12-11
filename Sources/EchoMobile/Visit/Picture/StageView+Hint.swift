#if os(iOS)
  import UIKit

  extension StageView {
    /// The view moved, to the picture's view at `scale` as if scrolled to `offset`: the zoom hint says the zoom and the
    /// part that shows while the person moves it by hand (``ZoomHint``), and goes a moment after the last move.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What moved it; nil for the stage laying itself out.
    func hintFollows(scale: CGFloat, offset: CGPoint, by mover: ZoomHint.Mover?) {
      guard let mover, let pane, let fit = pane.fit, let points = pane.points, points.width > 0,
        let display = pane.shape, let fitName = pane.chrome?.fit
      else {
        return
      }
      guard hintRule.moved(by: mover, at: Self.now) else {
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

    // One wait at a time for the hint to go, waiting on while moves by hand go on.
    private func waitToHideHint() {
      guard hintTimer == nil else {
        return
      }
      // Unstructured: the hint goes a moment after the last move; the stage cancels the wait as it goes.
      hintTimer = Task { [weak self] in
        while let wait = self?.hintRule.goes(after: Self.now) {
          guard (try? await Task.sleep(for: wait)) != nil else {
            return
          }
        }
        self?.hintRule.went()
        self?.hint.hide()
        self?.hintTimer = nil
      }
    }

    // The time now, as the hint's rule counts it.
    private static var now: Duration {
      .seconds(CACurrentMediaTime())
    }
  }
#endif
