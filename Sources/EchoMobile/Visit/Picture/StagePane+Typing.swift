import CoreGraphics
import EchoWire

extension StagePane {
  /// The zoom to type starts at `zoom`, the device's, and `keep` keeps a new one the person pinches to while typing.
  ///
  /// - Parameters:
  ///   - zoom: The zoom to type, in screen points for each of the Mac's points.
  ///   - keep: Keeps a new one.
  func typeAt(_ zoom: CGFloat, keep: @escaping (CGFloat) -> Void) {
    typingZoom = TypingZoom(zoom: zoom)
    keepTypingZoom = keep
  }

  /// The person moved the view by hand, zooming to a zoom or panning: the caret isn't followed until they type, and
  /// the zoom to type takes it in (``TypingZoom/personMoved(to:fit:typing:)``). A zoom asked while their fingers
  /// zoomed is let go, so nothing zooms over what they came to.
  ///
  /// - Parameter value: The zoom they came to; nil for a pan.
  func movedByHand(to value: CGFloat?) {
    caretFollow.handMoved()
    if value != nil {
      zoomStopped()
    }
    guard let fit else {
      return
    }
    let kept = typingZoom.zoom
    typingZoom.personMoved(to: value, fit: fit, typing: keyboardUp)
    if typingZoom.zoom != kept {
      keepTypingZoom(typingZoom.zoom)
    }
  }

  /// The visit ends, and the zoom to type with it, as if the person put the keyboard away: the zoom and the middle
  /// from before come back at once, before the zoom is kept for the display, so the zoom kept is the person's own and
  /// the next visit's keyboard zooms afresh.
  func endTypingZoom() {
    if let back = typingZoom.keyboardWent(byPerson: true) {
      take(back.zoom, middle: back.middle)
    }
  }

  /// Follows the input for the zoom to type and the caret: Echo's keyboard coming or going over the picture while
  /// controlling, and each key typed.
  func followTyping() {
    let follower = StageFollower(
      controlChanged: { [weak self] _ in self?.keyboardChanged() },
      keysChanged: { [weak self] in self?.keyboardChanged() },
      typed: { [weak self] in self?.keyTyped() }
    )
    input.follow(for: self, follower)
  }

  /// The caret the Mac told: a zoomed view follows it while the person types (``CaretFollow``); an app that tells none
  /// is never followed.
  ///
  /// - Parameter region: The caret; nil where the app won't say.
  func caretHeard(_ region: Region?) {
    caret = region.map {
      CGRect(
        x: Pointer.share($0.x),
        y: Pointer.share($0.y),
        width: Pointer.share($0.width),
        height: Pointer.share($0.height)
      )
    }
    guard let caret, zoom != .fit, caretFollow.follows(at: input.elapsed(), keyboardUp: keyboardUp) else {
      return
    }
    followCaret(caret)
  }

  // Echo's keyboard came over the picture while controlling, or went: the zoom to type begins, or ends.
  private func keyboardChanged() {
    let up = input.typing && input.controlling
    guard up != keyboardUp else {
      return
    }
    keyboardUp = up
    let byFocus = focusHides
    focusHides = false
    guard let fit else {
      return
    }
    if up {
      let anchor = TypingZoom.anchor(caret: caret, click: place, pointer: input.pointerPoint(in: Self.unit))
      if let target = typingZoom.keyboardCame(over: zoom, middle: middle, fit: fit) {
        zoomTyping(target, about: anchor, middle: anchor)
      }
    } else if let back = typingZoom.keyboardWent(byPerson: !byFocus) {
      zoomTyping(back.zoom, about: back.middle ?? Self.centre, middle: back.middle)
    }
  }

  // Zooms to type, or back from it, on the stage's settle spring; once the stage's own zoom rests if one moves, so the
  // zoom never changes under the fingers; at once with no stage.
  private func zoomTyping(_ target: StageZoom, about anchor: CGPoint, middle: CGPoint?) {
    answered(zoomToType(target, anchor), target, middle: middle) {
      $0.zoomTyping(target, about: anchor, middle: middle)
    }
  }

  // A key or text went to the Mac: the caret is followed again.
  private func keyTyped() {
    caretFollow.typed(at: input.elapsed())
  }

  // A picture one point each way, whose points are shares.
  private static let unit = CGSize(width: 1, height: 1)
}
