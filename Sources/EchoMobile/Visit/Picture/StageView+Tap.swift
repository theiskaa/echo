#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// Fingers' taps: clicks on the Mac, and what a tap does while the person only watches.
  extension StageView {
    /// A tap of one finger or two: two fingers' a right click, there in Touch mode and at the drawn pointer in Trackpad
    /// mode, and one finger's, in Touch mode, a click there with a ring; while watching, the hint. Only the tap of as
    /// many fingers as were down acts.
    @objc func fingersTapped(_ tap: UITapGestureRecognizer) {
      let kind = gestures.kind(of: tap)
      guard tap.state == .ended, fingers.gestures.taps(kind.fingers ?? 1) else {
        return
      }
      holdMark.cancel()
      let here = tap.location(in: self)
      guard kind == .tap else {
        click(Click.secondary, at: tap.location(in: canvas), ring: nil)
        return
      }
      tapped(as: fingers.landing.stroke, at: here)
    }

    /// A finger lifted at `point`: while watching, one that slid over the picture at Fit, as if to scroll the Mac,
    /// bounces Control as a tap does. One that panned or zoomed the picture doesn't, nor one in from the window's edge,
    /// which brings in the list of Macs, nor one that scrolled the Mac until control stopped under it.
    func watchedSlideEnded(at point: CGPoint) {
      guard !gestures.holdsOff, !scroller.isScrollEnabled, zooming.isIdle, let slide = fingers.gestures.loneSlide else {
        return
      }
      let landing = CGPoint(x: point.x - slide.x, y: point.y - slide.y)
      guard onPicture(landing), !StageRules.swipesBack(from: convert(landing, to: nil).x, moved: slide) else {
        return
      }
      fingers.slideAnswered = pane?.input.bounceControl() == true
    }

    /// One finger's tap, in Touch mode or while watching: a click there. Nothing while its stroke steps the Mac's
    /// switcher, or once its slide bounced Control, as UIKit reads a short slide as a tap too.
    ///
    /// - Parameters:
    ///   - stroke: The stroke it began.
    ///   - here: Where it was, on the stage.
    func tapped(as stroke: FingerStroke, at here: CGPoint) {
      guard stroke != .switcher, !fingers.slideAnswered else {
        return
      }
      click(Click.primary, at: convert(here, to: canvas), ring: here)
    }

    // A finger on the picture over a pad in an upright roomy room puts Trackpad mode's pointer under it, felt once a
    // stroke.
    func place(at point: CGPoint) {
      let size = canvas.bounds.size
      guard let at = pane?.input.pointerPlaced(at: point, in: size) else {
        return
      }
      marks.showPointer(at: at)
      pane?.place(at, in: size)
    }

    /// A double tap while watching zooms the picture to 100% about it, and from any zoom past Fit back to Fit; held and
    /// dragged instead, it zooms with the finger.
    @objc func doubleTapped(_ second: UILongPressGestureRecognizer) {
      oneFingerZoom(second.state, at: second.location(in: self))
    }

    /// A click of a tap: where it landed in Touch mode, with a ring there where one is asked for, or at the drawn
    /// pointer in Trackpad mode, where the tap is felt as a trackpad's click is.
    func click(_ button: UInt8, at point: CGPoint, ring: CGPoint?) {
      let size = canvas.bounds.size
      let time = Duration.seconds(CACurrentMediaTime())
      guard let place = pane?.input.tap(button, at: point, in: size, time: time) else {
        return
      }
      switch place {
      case .finger:
        if let ring {
          marks.ring(at: ring)
        }
      case .pointer(let point):
        marks.showPointer(at: point)
      }
      pane?.place(place.point, in: size)
    }

    /// Three fingers' tap: Look Up.
    @objc func threeFingersTapped(_ tap: UITapGestureRecognizer) {
      guard tap.state == .ended, fingers.gestures.taps(StageGesture.systemFingers) else {
        return
      }
      pane?.input.lookUp(at: tap.location(in: canvas), in: canvas.bounds.size)
    }
  }
#endif
