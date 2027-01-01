#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The zooms the person makes by hand: a pinch, a scroll with ⌘, and a double tap or its drag.
  extension StageView {
    /// A pinch of fingers or of a trackpad zooms the picture about the fingers' middle, which moves with them, or
    /// about Trackpad mode's pointer, which stays still. While it moves it follows the fingers each frame, counted from
    /// their landing, a transform of what is already drawn scaling it, so it stays smooth whatever the link does,
    /// giving a little past either end; let through after the fingers moved, it catches up what they did meanwhile over
    /// a moment (``PinchCatchUp``) rather than jumping there. A trackpad's pinch begun while a zoom settles takes it
    /// from where it shows. Let go, it is carried on by its speed onto where it comes to rest
    /// (``PictureZoom/landing(_:speed:fit:)``), the Mac is asked at once for what will show there, and it settles there
    /// on a spring with no bounce, then is laid out again in true points.
    ///
    /// - Parameters:
    ///   - pinch: The pinch.
    ///   - point: Where the fingers' middle or the pointer is, on the stage.
    ///   - since: Where the fingers landed on the stage, and how far they have spread since, as a share of their first
    ///     distance; nil for a trackpad's pinch, counted from its start.
    func zoom(
      _ pinch: UIPinchGestureRecognizer,
      about point: CGPoint,
      since: (landed: CGPoint, spread: CGFloat)? = nil
    ) {
      let speed = pinch.scale > 0 ? pinch.velocity / pinch.scale : .zero
      switch pinch.state {
      case .began, .changed:
        if case .settling = zooming {
          catchZoom()
        }
        let landed = since?.landed ?? point
        if let begun = beginZoom(about: landed) {
          let travel = CGPoint(x: point.x - landed.x, y: point.y - landed.y)
          let left = PinchCatchUp(
            spread: since?.spread ?? pinch.scale,
            travel: travel,
            speed: speed,
            at: pane?.refreshTime() ?? .zero,
            lengths: Motion.pinchCatchUp
          )
          // With Reduce Motion it shows all they did at once.
          let hand = PinchHand(landed: landed, left: marks.reduceMotion ? nil : left)
          zooming = .following(StageFollow(pinch: begun, hand: hand))
        }
        follow(since?.spread ?? pinch.scale, about: point, speed: speed)
      case .ended:
        let leaves = asksOut
        endZoom(speed: speed)
        if leaves {
          pane?.events.pinchedOut()
        }
      case .cancelled, .failed:
        endZoom(speed: .zero)
      default:
        break
      }
    }

    /// A pinch of fingers that zoomed the picture is no pinch after all, as they are told a scroll or a third finger
    /// joins them: the zoom goes back to where it began, about where they landed, from the speed it has. It was never
    /// the person's zoom, so a zoom to type still comes back as the keyboard goes, and a finger landing as it goes back
    /// finishes it there. With no Fit to go back to, as the room went, it stops where it is.
    func giveBackZoom() {
      guard case .following(let follow) = zooming else {
        return
      }
      pane?.pinchEnds()
      guard let fit = pane?.fit else {
        stopZoom()
        return
      }
      var pinch = follow.pinch
      let speed = PictureZoom.shownSpeed(follow.hand?.speed ?? .zero, shown: pinch.shown, fit: fit)
      if trackpadPointer == nil, let landed = follow.hand?.landed {
        pinch.at = landed
      }
      settle(pinch, to: PictureZoom(pinch.from, fit: fit), speed: speed, fades: false, by: .hand, givesBack: true)
    }

    // The fingers ask for `spread`, counted from their landing, about `point`, moving at `speed`, in log a second: the
    // picture shows it, less what it has still to catch up of what they did before it was let through.
    private func follow(_ spread: CGFloat, about point: CGPoint, speed: CGFloat) {
      guard case .following(var follow) = zooming, var hand = follow.hand else {
        moveZoom(spread, about: point)
        return
      }
      let shown = hand.ask(spread, at: point, speed: speed, now: pane?.refreshTime() ?? .zero)
      follow.hand = hand
      zooming = .following(follow)
      moveZoom(shown.spread, about: shown.at)
    }

    /// A refresh while a zoom is under way: a pinch still catching up shows more of what its fingers asked for, and a
    /// settle steps on.
    ///
    /// - Parameter link: The refresh.
    func stepZoom(_ link: CADisplayLink) {
      if case .following(let follow) = zooming, let hand = follow.hand, hand.left != nil {
        self.follow(hand.spread, about: hand.at, speed: hand.speed)
        return
      }
      stepSettle(link)
    }

    /// A trackpad's or mouse's scroll with ⌘ while watching zooms the picture about the pointer, as a pinch does:
    /// ``PictureZoom/scrollStep`` points of scroll zoom by a quarter, up zooming in. What it scrolled as it began or
    /// ended counts too, as a mouse wheel's one notch may come all as it begins.
    ///
    /// - Parameters:
    ///   - state: The scroll's state.
    ///   - scrolled: How far it scrolled down since the last, in points.
    ///   - point: Where the pointer is, on the stage.
    func zoom(_ state: UIGestureRecognizer.State, scrolled: CGFloat, about point: CGPoint) {
      switch state {
      case .began:
        scrollSpread = 1
        if case .settling = zooming {
          catchZoom()
        }
        beginZoom(about: point)
        if scrolled != .zero {
          scrollZoom(scrolled, about: point)
        }
      case .changed:
        scrollZoom(scrolled, about: point)
      case .ended:
        if scrolled != .zero {
          scrollZoom(scrolled, about: point)
        }
        endZoom(speed: .zero)
      case .cancelled, .failed:
        endZoom(speed: .zero)
      default:
        break
      }
    }

    // The scroll with ⌘ zooms on by how far it scrolled down since the last, in points.
    private func scrollZoom(_ scrolled: CGFloat, about point: CGPoint) {
      scrollSpread *= PictureZoom.scrolled(scrolled)
      moveZoom(scrollSpread, about: point)
    }

    /// The second touch of a double tap while watching: lifted before it moves past ``StageGesture/tapSlack`` any way
    /// it is the double tap; dragged past it, up zooms in and down zooms out about where it landed, as a scroll with ⌘
    /// does for each point it moves, and lifted it settles as a pinch does. Lifted past the slack with no zoom under
    /// way, it does nothing.
    ///
    /// - Parameters:
    ///   - state: The touch's state.
    ///   - point: Where it is, on the stage.
    func oneFingerZoom(_ state: UIGestureRecognizer.State, at point: CGPoint) {
      switch state {
      case .began:
        secondTouch = (point, false)
      case .changed:
        guard let landed = secondTouch?.at else {
          return
        }
        if secondTouch?.moved == false, hypot(point.x - landed.x, point.y - landed.y) > StageGesture.tapSlack {
          secondTouch?.moved = true
          beginZoom(about: landed)
        }
        if !zooming.isIdle {
          moveZoom(PictureZoom.scrolled(point.y - landed.y), about: landed)
        }
      case .ended:
        if let second = secondTouch, !second.moved, zooming.isIdle {
          zoomInOrOut(about: second.at)
        } else {
          endZoom(speed: .zero)
        }
        secondTouch = nil
      case .cancelled, .failed:
        endZoom(speed: .zero)
        secondTouch = nil
      default:
        break
      }
    }

    /// A double tap while watching zooms about `point` (``PictureZoom/doubleTap(from:fit:)``).
    ///
    /// - Parameter point: Where, on the stage.
    func zoomInOrOut(about point: CGPoint) {
      guard let pane, let fit = pane.fit else {
        return
      }
      zoom(to: PictureZoom.doubleTap(from: pane.restsFilling ? .fit : pane.zoom, fit: fit), about: point)
    }

    private func moveZoom(_ spread: CGFloat, about point: CGPoint) {
      guard case .following(var follow) = zooming, let pane, let fit = pane.fit else {
        return
      }
      let moved = Log.signposter.beginInterval("Zoom move")
      defer {
        Log.signposter.endInterval("Zoom move", moved)
      }
      let shown = shownZoom(follow, at: spread, fit: fit)
      follow.pinch.shown = shown
      follow.isSmaller = fills && shown < fit
      pane.livePinch.zoom = shown / fit
      if trackpadPointer == nil {
        follow.pinch.at = point
      }
      if follow.tick.shows(shown, least: fit, most: PictureZoom.top(fit: fit)) {
        pane.input.haptics.feel(.zoomStop)
      }
      let leaves = fills && follow.leaves(fit: fit)
      if let felt = follow.hand?.feltOut, felt != leaves {
        pane.input.haptics.feel(.zoomStop)
      }
      follow.hand?.feltOut = leaves
      zooming = .following(follow)
      if shown > fit {
        takeRoom(for: shown)
        zoomMoves(true)
      }
      show(follow.pinch)
      pane.pinched(to: shown) { [weak self] value in
        self?.ahead(at: value)
      }
    }

    // Whether the pinch under way asks to leave full screen.
    private var asksOut: Bool {
      guard fills, case .following(let follow) = zooming, let fit = pane?.fit else {
        return false
      }
      return follow.leaves(fit: fit)
    }

    // What a zoom shows with its fingers spread this far: a little past either end; where the picture fills the glass,
    // only a pinch on its way out shows less than that, and with Reduce Motion none does.
    private func shownZoom(_ follow: StageFollow, at spread: CGFloat, fit: CGFloat) -> CGFloat {
      let asked = follow.pinch.asked(at: spread)
      guard fills, asked < fit else {
        return PictureZoom.shown(asked, fit: fit, gives: !marks.reduceMotion)
      }
      let pinches = follow.hand != nil && !marks.reduceMotion
      return pinches ? PinchOut.shown(from: follow.pinch.from, asked: asked, fit: fit) : fit
    }

    // What shows where the pinch under way reaches `value` from where it holds, past Fit and short of the most, and the
    // pixels all of the display takes there; nil once no pinch is under way, or at Fit.
    private func ahead(at value: CGFloat) -> (part: CGRect, pixels: CGSize)? {
      guard case .following(let follow) = zooming, let fit = pane?.fit else {
        return nil
      }
      let target = min(value, PictureZoom.top(fit: fit))
      guard target > fit else {
        return nil
      }
      let (landed, laid) = landing(of: follow.pinch, at: .zoomed(target), target: target)
      return (landed.part.rect, laid.viewport)
    }

    private func endZoom(speed: CGFloat) {
      guard case .following(let follow) = zooming else {
        return
      }
      pane?.pinchEnds()
      guard let fit = pane?.fit else {
        stopZoom()
        return
      }
      var pinch = follow.pinch
      // Let go before it caught up, it lands from all the fingers asked for, about where they are, its spring starting
      // from what shows.
      if let hand = follow.hand, hand.left != nil {
        pinch.shown = shownZoom(follow, at: hand.spread, fit: fit)
        pinch.at = trackpadPointer == nil ? hand.at : pinch.at
      }
      // Past an end the picture showed moving slower than the fingers, by its give.
      let shows = marks.reduceMotion ? .zero : PictureZoom.shownSpeed(speed, shown: pinch.shown, fit: fit)
      let landing = PictureZoom.landing(pinch.shown, speed: shows, fit: fit)
      settle(pinch, to: landing, speed: shows, fades: false, by: .hand)
    }
  }
#endif
