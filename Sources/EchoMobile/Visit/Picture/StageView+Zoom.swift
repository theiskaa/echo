#if os(iOS)
  import EchoUI
  import UIKit

  extension StageView: UIScrollViewDelegate {
    /// The scroll view zooms the picture's own view, as a zoom under way scales it.
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
      canvas
    }

    /// The picture scrolled: the pane keeps the middle of what shows, while no zoom moves it.
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
      guard zooming == nil, let layout, let part = shownPart(layout) else {
        return
      }
      pane?.scrolled(to: CGPoint(x: part.midX, y: part.midY))
    }

    /// A pan is let go: the Mac is asked at once for what will show where its coast comes to rest.
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
      guard let layout else {
        return
      }
      let speed = scroller.panGestureRecognizer.velocity(in: scroller)
      let now = scroller.contentOffset
      let coast = decelerate ? Self.coast : .zero
      let rest = layout.offset(CGPoint(x: now.x - speed.x * coast, y: now.y - speed.y * coast), room: uncovered.size)
      rests(at: rest)
    }

    /// A pan's coast came to rest.
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
      rests(at: scroller.contentOffset)
    }

    /// A move of the picture the stage made itself, as an edge's reach, came to rest.
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
      rests(at: scroller.contentOffset)
    }

    /// A pinch of fingers or of a trackpad zooms the picture about `point`, which moves with the fingers, or stays
    /// still at Trackpad mode's pointer. While it moves it follows the fingers each frame, the scroll view's zoom
    /// scaling the picture's view as laid out, so it stays smooth whatever the link does, giving a little past either
    /// end. Let go, it is carried on by its speed onto where it comes to rest (``StageZoom/landing(_:speed:fit:)``),
    /// the Mac is asked at once for what will show there, and it settles there on a spring with no bounce, then is laid
    /// out again in true points.
    ///
    /// - Parameters:
    ///   - state: The gesture's state.
    ///   - spread: How far the fingers have spread, as the gesture measures it.
    ///   - speed: How fast, in log zoom a second.
    ///   - point: Where the fingers' middle or the pointer is, on the stage.
    func zoom(_ state: UIGestureRecognizer.State, spread: CGFloat, speed: CGFloat, about point: CGPoint) {
      switch state {
      case .began:
        beginZoom(spread, about: point)
      case .changed where zooming == nil:
        beginZoom(spread, about: point)
      case .changed:
        moveZoom(spread, about: point)
      case .ended:
        endZoom(speed: speed)
      case .cancelled, .failed:
        endZoom(speed: .zero)
      default:
        break
      }
    }

    /// Shows a zoom under way: the scroll view's zoom scales the picture's view about the anchor, the picture keeping
    /// its top while shorter than what shows, and centred across while narrower; the drawn pointer keeps its size.
    ///
    /// - Parameter zooming: The zoom.
    func show(_ zooming: StagePinch) {
      let scale = zooming.scale(for: zooming.shown)
      scroller.zoomScale = scale
      marks.keepSize(under: scale)
      scroller.contentOffset = offset(zooming, scale: scale)
    }

    /// Trackpad mode's pointer, moved by a finger while the person controls a zoomed picture, moves the view along once
    /// it nears an edge of what shows, by as far as it went past the margin (``PointerPush``), so it never leaves the
    /// screen; at the display's edge the view stops and the pointer goes on.
    ///
    /// - Parameter pointer: Where the pointer is, on the stage.
    /// - Returns: Whether the view follows the pointer this way, rather than gliding.
    func push(toward pointer: CGPoint) -> Bool {
      guard zooming == nil, let pane, pane.input.controlling, let layout, !layout.fits else {
        return false
      }
      let push = PointerPush.push(pointer, in: uncovered)
      if push != .zero {
        let now = scroller.contentOffset
        scroller.contentOffset = layout.offset(CGPoint(x: now.x + push.dx, y: now.y + push.dy), room: uncovered.size)
        pushed = CGPoint(x: Self.way(push.dx), y: Self.way(push.dy))
      }
      return true
    }

    /// The finger that moved the pointer lifted: the Mac is asked for what shows, the part reaching ahead the way the
    /// view was last pushed.
    func pushEnded() {
      guard pushed != .zero, let pane, let layout else {
        return
      }
      pane.shows(shownPart(layout), pixels: layout.viewport, zoom: pane.zoomed, heading: pushed)
      pushed = .zero
    }

    // Which way a move goes, by sign: none for none.
    private static func way(_ move: CGFloat) -> CGFloat {
      move == .zero ? .zero : move < .zero ? -1 : 1
    }

    // How long a pan's coast carries on after the lift, as its speed projects: a scroll view's normal deceleration,
    // 0.998 a millisecond, to rest.
    private static let coast: CGFloat = 0.499

    // A pan rests at `offset`, or is let go to rest there: the Mac is asked for what shows there.
    private func rests(at offset: CGPoint) {
      guard zooming == nil, let pane, let layout else {
        return
      }
      pane.shows(shownPart(layout, at: offset), pixels: layout.viewport, zoom: pane.zoomed)
    }

    private func beginZoom(_ spread: CGFloat, about point: CGPoint) {
      guard zooming == nil, let pane, let fit = pane.fit, let points = pane.points, points.width > 0,
        canvas.bounds.width > 0
      else {
        return
      }
      let size = canvas.bounds.size
      let anchor = trackpadPointer ?? point
      let under = convert(anchor, to: canvas)
      // The picture's own pan ends: the pinch moves the picture now.
      let pan = scroller.panGestureRecognizer
      if pan.isEnabled {
        pan.isEnabled = false
        pan.isEnabled = true
      }
      let from = pane.zoomed ?? fit
      zooming = StagePinch(
        anchor: CGPoint(x: under.x / size.width, y: under.y / size.height),
        from: from,
        spread: spread,
        laidOut: size.width / points.width,
        shown: from,
        at: anchor
      )
      tick = ZoomTick()
      pane.zoomBegan()
    }

    private func moveZoom(_ spread: CGFloat, about point: CGPoint) {
      guard var zooming, !zooming.settling, let pane, let fit = pane.fit else {
        return
      }
      let shown = StageZoom.shown(zooming.asked(at: spread), fit: fit, gives: !marks.reduceMotion)
      zooming.shown = shown
      zooming.at = trackpadPointer == nil ? point : zooming.at
      self.zooming = zooming
      if tick.shows(shown, least: fit, most: StageZoom.top(fit: fit)), pane.haptics() {
        pressFeel.impactOccurred()
      }
      if shown > fit {
        pane.zoomLeftFit(at: shown)
      }
      show(zooming)
    }

    /// A double tap while watching: the picture zooms to 100% about `point`, or as far as it goes where Fit is past
    /// 100%, and from any zoom past Fit back to Fit.
    ///
    /// - Parameter point: Where, on the stage.
    func zoomInOrOut(about point: CGPoint) {
      guard let pane, let fit = pane.fit else {
        return
      }
      zoom(to: pane.zoom == .fit ? StageZoom(fit < 1 ? 1 : StageZoom.top(fit: fit), fit: fit) : .fit, about: point)
    }

    /// The picture zooms to `target` about `point` on the settle spring, as no finger drives it; at once with Reduce
    /// Motion.
    ///
    /// - Parameters:
    ///   - target: The zoom.
    ///   - point: What stays where it is, on the stage.
    func zoom(to target: StageZoom, about point: CGPoint) {
      guard zooming == nil, let pane, let fit = pane.fit else {
        return
      }
      beginZoom(1, about: point)
      guard let zooming else {
        return
      }
      if target != .fit {
        pane.zoomLeftFit(at: target.value(fit: fit))
      }
      settle(zooming, to: target, speed: .zero)
    }

    private func endZoom(speed: CGFloat) {
      guard let zooming, !zooming.settling, let fit = pane?.fit else {
        return
      }
      let landing = StageZoom.landing(zooming.shown, speed: marks.reduceMotion ? .zero : speed, fit: fit)
      settle(zooming, to: landing, speed: speed)
    }

    /// VoiceOver's ways to zoom: Zoom In and Zoom Out a step, Fit and 100%, each about the middle of what shows.
    ///
    /// - Parameters:
    ///   - fit: Fit's name.
    ///   - actual: 100%'s name.
    /// - Returns: The actions.
    func zoomActions(fit: String, actual: String) -> [UIAccessibilityCustomAction] {
      [
        UIAccessibilityCustomAction(name: MobileWords.zoomIn) { [weak self] _ in self?.step(in: true) ?? false },
        UIAccessibilityCustomAction(name: MobileWords.zoomOut) { [weak self] _ in self?.step(in: false) ?? false },
        UIAccessibilityCustomAction(name: fit) { [weak self] _ in self?.zoomInMiddle(to: .fit) ?? false },
        UIAccessibilityCustomAction(name: actual) { [weak self] _ in self?.zoomInMiddle(to: .zoomed(1)) ?? false },
      ]
    }

    // A step in or out of the zoom's steps, about the middle of what shows.
    private func step(in zoomingIn: Bool) -> Bool {
      guard let pane, let fit = pane.fit else {
        return false
      }
      return zoomInMiddle(to: StageZoom.step(from: pane.zoomed ?? fit, fit: fit, in: zoomingIn))
    }

    /// Zooms on the settle spring about the middle of what shows, while the stage is in a window and laid out at a
    /// known display.
    ///
    /// - Parameter target: The zoom.
    /// - Returns: Whether it zooms.
    func zoomInMiddle(to target: StageZoom) -> Bool {
      guard window != nil, zooming == nil, layout != nil, pane?.fit != nil, pane?.shape != nil else {
        return false
      }
      zoom(to: target, about: CGPoint(x: uncovered.midX, y: uncovered.midY))
      return true
    }

    // A zoom let go, or asked for, comes to rest at `landing`: the Mac is asked at once for what will show there, and
    // it settles there, then is laid out again in true points.
    private func settle(_ zooming: StagePinch, to landing: StageZoom, speed: CGFloat) {
      guard let pane, let fit = pane.fit else {
        return
      }
      var zooming = zooming
      let target = landing.value(fit: fit)
      let rest = StageLayout(
        room: scroller.bounds.size,
        zoom: landing == .fit ? nil : target,
        display: pane.shape,
        points: pane.points,
        nativeScale: nativeScale
      )
      zooming.settling = true
      let from = zooming.shown
      zooming.shown = target
      self.zooming = zooming
      let scale = zooming.scale(for: target)
      let resting = rest.offset(offset(zooming, scale: scale), room: uncovered.size)
      let part = shownPart(rest, at: resting)
      let middle = part.map { CGPoint(x: $0.midX, y: $0.midY) } ?? pane.middle ?? .zero
      pane.shows(part, pixels: rest.viewport, zoom: landing == .fit ? nil : target)
      settle(from: from, to: target, speed: speed, scale: scale, offset: resting) { [weak self] in
        self?.zooming = nil
        self?.pane?.zoomed(to: landing, middle: middle)
        self?.setNeedsLayout()
        self?.layoutIfNeeded()
      }
    }

    // The settle: a spring with no bounce from the fingers' own speed, held so it never overshoots; at once with
    // Reduce Motion.
    private func settle(
      from: CGFloat,
      to target: CGFloat,
      speed: CGFloat,
      scale: CGFloat,
      offset: CGPoint,
      then done: @escaping () -> Void
    ) {
      let moves = {
        self.scroller.zoomScale = scale
        self.scroller.contentOffset = offset
      }
      guard !marks.reduceMotion, from > 0, target > 0, from != target else {
        moves()
        done()
        return
      }
      let distance = log(target) - log(from)
      let start = SpringSpeed.start(speed, from: log(from), to: log(target), response: Motion.zoomSettle)
      let timing = UISpringTimingParameters(dampingRatio: 1, initialVelocity: CGVector(dx: start / distance, dy: .zero))
      let settle = UIViewPropertyAnimator(duration: Motion.zoomSettle, timingParameters: timing)
      settle.addAnimations(moves)
      settle.addCompletion { _ in done() }
      settle.startAnimation()
    }

    // Where the scroll view scrolls to show a zoom about its anchor at `scale`: the anchor's share of the picture
    // under where it stands; a picture shorter than what shows at its top, and one narrower centred across.
    private func offset(_ zooming: StagePinch, scale: CGFloat) -> CGPoint {
      let size = CGSize(width: canvas.bounds.width * scale, height: canvas.bounds.height * scale)
      let room = uncovered.size
      let at = CGPoint(x: zooming.at.x - scroller.frame.minX, y: zooming.at.y - scroller.frame.minY - coverTop)
      var offset = CGPoint(x: zooming.anchor.x * size.width - at.x, y: zooming.anchor.y * size.height - at.y)
      if size.width < room.width {
        offset.x = -(room.width - size.width) / 2
      }
      if size.height <= room.height {
        offset.y = -coverTop
      }
      return offset
    }

    // Where Trackpad mode's drawn pointer is on the stage while it shows and the person controls the Mac, which a
    // pinch of fingers zooms about; nil otherwise.
    private var trackpadPointer: CGPoint? {
      guard let input = pane?.input, input.controlling, input.touchMode == .trackpad, marks.showsPointer else {
        return nil
      }
      return convert(input.pointerPoint(in: canvas.bounds.size), from: canvas)
    }
  }
#endif
