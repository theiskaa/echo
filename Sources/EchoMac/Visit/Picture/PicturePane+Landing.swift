import AppKit
import EchoFront
import EchoUI

extension PicturePane {
  /// Where a zoom from what shows now rests at `value`: about the zoom's anchor, or with `middle` in the middle of what
  /// shows.
  func landing(_ pinch: PicturePinch, at value: CGFloat, middle: CGPoint?) -> ZoomLanding? {
    guard let scroll = scroll(at: value) else {
      return nil
    }
    let room = zoomRoom
    return ZoomLanding(
      pinch,
      at: value,
      stands: (CGRect(origin: .zero, size: room), room),
      scroll: scroll,
      picture: shownSize,
      coverTop: .zero,
      middle: middle
    )
  }

  /// The way to `landed` from where the picture shows now, setting off at `speed`, and what shows at `drift`; quicker
  /// for a short way than a long one.
  func way(to landed: ZoomLanding, speed: CGFloat, drift: CGPoint?) -> ZoomSettle {
    landed.settle(
      from: 1,
      showing: CGPoint(x: -scrolledTo.x, y: -scrolledTo.y),
      in: CGRect(origin: .zero, size: zoomRoom),
      speed: speed,
      drift: drift,
      response: Motion.zoomSettle,
      snap: Motion.zoomSnap
    )
  }

  /// The zoom between the one shown and `value` furthest out that shows only what the picture showing covers, as a zoom
  /// out on its way there would show it; nil where what shows now already leaves it, or none is further out than now.
  func edge(of pinch: PicturePinch, towards value: CGFloat, middle: CGPoint?) -> CGFloat? {
    guard let drawn = placing.shownShare else {
      return nil
    }
    // Within the picture showing itself, never into the slack a move is allowed past it, as what shows at rest is
    // rounded to whole pixels.
    let covers = { (zoom: CGFloat) in
      self.landing(pinch, at: zoom, middle: middle)
        .map { drawn.contains($0.part.rect) } ?? false
    }
    guard value > 0, pinch.laidOut > value, covers(pinch.laidOut) else {
      return nil
    }
    var bounds = (out: log(value), shown: log(pinch.laidOut))
    for _ in 0..<Self.edgeSteps {
      let half = (bounds.out + bounds.shown) / 2
      if covers(exp(half)) {
        bounds.shown = half
      } else {
        bounds.out = half
      }
    }
    let edge = exp(bounds.shown)
    return edge < pinch.laidOut ? edge : nil
  }

  // The halvings the edge of the picture showing is found in: a sixty-five-thousandth of the way in log zoom, well
  // under a pixel at any zoom.
  private static let edgeSteps = 16

  /// Whether a settle has nothing left that shows: its size and its scroll each within half of one of this Mac's pixels
  /// of where they rest, as a pinch let go where it stood, so it rests at once rather than stepping a spring that
  /// moves nothing.
  func rests(_ motion: ZoomSettle) -> Bool {
    let size = shownSize
    let pixel = 1 / picture.scale.factor
    let grows = abs(motion.toScale - motion.fromScale) * max(size.width, size.height)
    let moves = max(abs(motion.toOffset.x - motion.fromOffset.x), abs(motion.toOffset.y - motion.fromOffset.y))
    return grows < pixel / 2 && moves < pixel / 2
  }
}
