import AppKit
import EchoFront

extension PicturePane {
  /// A step of the pinch under way: where it moves slowly, or holds still a moment, over a picture clearly coarser than
  /// it shows, the other Mac is asked once for what will show at the zoom it reaches as the answer comes, so detail
  /// comes before the fingers lift (``PinchAsk``), and then nothing more is waited for. Where it rests asks afresh as
  /// it settles.
  func pinchMoved() {
    guard case .following(let pinch) = zooms.phase, !zooms.pinchAsk.asked else {
      return
    }
    let pause = after(PinchAsk.pause) { pane in
      pane.askAhead()
    }
    zooms.pinchMoved(to: pinch.shown, at: elapsed(), pause: pause)
    askAhead()
  }

  // Asks for what the pinch under way will show, if it asks now.
  private func askAhead() {
    guard case .following(let pinch) = zooms.phase, let fit = fitValue else {
      return
    }
    let shown = wholePixels(at: pinch.shown)
    guard let ahead = zooms.pinchAhead(shown, at: elapsed(), answer: zooms.askTime.answer) else {
      return
    }
    let value = min(max(ahead, fit), PictureZoom.top(fit: fit))
    guard value > fit, let scroll = scroll(at: value) else {
      return
    }
    let room = zoomRoom
    let landed = ZoomLanding(
      PicturePinch(anchor: pinch.anchor, from: pinch.shown, laidOut: pinch.shown, shown: pinch.shown, at: pinch.at),
      at: value,
      stands: (CGRect(origin: .zero, size: room), room),
      scroll: scroll,
      picture: shownSize,
      coverTop: .zero,
      middle: nil
    )
    if zooms.ask(shown: landed.part.rect, zoom: value, picture: wholePixels(at: value), moving: true) {
      tellAsked()
    }
  }
}
