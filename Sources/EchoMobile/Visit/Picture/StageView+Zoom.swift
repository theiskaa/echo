#if os(iOS)
  import EchoUI
  import SwiftUI
  import UIKit
  import os

  extension StageView {
    /// A pinch of fingers or of a trackpad zooms the picture about the fingers' middle, which moves with them, or
    /// about Trackpad mode's pointer, which stays still. While it moves it follows the fingers each frame, counted from
    /// their landing, a transform of what is already drawn scaling it, so it stays smooth whatever the link does,
    /// giving a little past either end. Let go, it is carried on by its speed onto where it comes to rest
    /// (``StageZoom/landing(_:speed:fit:)``), the Mac is asked at once for what will show there, and it settles there
    /// on a spring with no bounce, then is laid out again in true points.
    ///
    /// - Parameters:
    ///   - pinch: The pinch.
    ///   - point: Where the fingers' middle or the pointer is, on the stage.
    func zoom(_ pinch: UIPinchGestureRecognizer, about point: CGPoint) {
      let speed = pinch.scale > 0 ? pinch.velocity / pinch.scale : .zero
      switch pinch.state {
      case .began, .changed:
        // Let through late, it shows at once where the fingers are, counted from their landing.
        if zooming == nil {
          beginZoom(StagePinch.landed, about: point)
        }
        moveZoom(pinch.scale, about: point)
      case .ended:
        endZoom(speed: speed)
      case .cancelled, .failed:
        endZoom(speed: .zero)
      default:
        break
      }
    }

    /// A trackpad's or mouse's scroll with ⌘ while watching zooms the picture about the pointer, as a pinch does:
    /// ``StageZoom/scrollStep`` points of scroll zoom by a quarter, up zooming in.
    ///
    /// - Parameters:
    ///   - state: The scroll's state.
    ///   - scrolled: How far it scrolled down since the last, in points.
    ///   - point: Where the pointer is, on the stage.
    func zoom(_ state: UIGestureRecognizer.State, scrolled: CGFloat, about point: CGPoint) {
      switch state {
      case .began:
        scrollSpread = 1
        beginZoom(scrollSpread, about: point)
      case .changed:
        scrollSpread *= StageZoom.scrolled(scrolled)
        moveZoom(scrollSpread, about: point)
      case .ended, .cancelled, .failed:
        endZoom(speed: .zero)
      default:
        break
      }
    }

    /// Shows a zoom under way as the fingers move: what the picture's view holds, as already drawn, is only transformed
    /// about the anchor (``PinchTransform``), so nothing is laid out, scrolled or drawn afresh each frame; the drawn
    /// pointer keeps its size.
    ///
    /// - Parameter zooming: The zoom.
    func show(_ zooming: StagePinch) {
      let scale = zooming.scale(for: zooming.shown)
      let offset = offset(zooming, scale: scale, in: scroller.frame, shown: uncovered.size)
      // On what the picture's view holds, so neither the view nor the scroll view sees it change.
      let transform = PinchTransform.transform(
        scale: scale,
        offset: offset,
        scrolled: scroller.bounds.origin,
        size: canvas.bounds.size
      )
      canvas.layer.sublayerTransform = CATransform3DMakeAffineTransform(transform)
      marks.keepSize(under: scale)
      standShown(shownFrame(scale: scale, offset: offset, in: scroller.frame))
    }

    /// Where the ring and the card stand for the picture at `scale` scrolled to `offset` in a scroll view standing at
    /// `frame`: round what shows of the picture, which is the picture where it is smaller than the scroll view, and the
    /// scroll view's edge where the picture fills it.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view is scrolled to.
    ///   - frame: Where the scroll view stands on the stage.
    /// - Returns: Their frame, on the stage.
    func shownFrame(scale: CGFloat, offset: CGPoint, in frame: CGRect) -> CGRect {
      let size = canvas.bounds.size
      let picture = CGRect(
        x: frame.minX - offset.x,
        y: frame.minY - offset.y,
        width: size.width * scale,
        height: size.height * scale
      )
      return picture.intersection(frame)
    }

    /// The second touch of a double tap while watching: lifted before it moves past ``StageGesture/tapSlack`` it is
    /// the double tap; dragged past it, up zooms in and down zooms out about where it landed, as a scroll with ⌘ does
    /// for each point it moves, and lifted it settles as a pinch does.
    ///
    /// - Parameters:
    ///   - state: The touch's state.
    ///   - point: Where it is, on the stage.
    func oneFingerZoom(_ state: UIGestureRecognizer.State, at point: CGPoint) {
      switch state {
      case .began:
        secondTouch = point
      case .changed:
        guard let landed = secondTouch else {
          return
        }
        let drag = point.y - landed.y
        if zooming == nil, abs(drag) > StageGesture.tapSlack {
          beginZoom(1, about: landed)
        }
        if zooming != nil {
          moveZoom(StageZoom.scrolled(drag), about: landed)
        }
      case .ended:
        if let landed = secondTouch, zooming == nil {
          zoomInOrOut(about: landed)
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

    /// A double tap while watching zooms about `point` (``StageZoom/doubleTap(from:fit:)``).
    ///
    /// - Parameter point: Where, on the stage.
    func zoomInOrOut(about point: CGPoint) {
      guard let pane, let fit = pane.fit else {
        return
      }
      zoom(to: StageZoom.doubleTap(from: pane.zoom, fit: fit), about: point)
    }

    /// The picture zooms to `target` about `point` on the settle spring, as no finger drives it; with Reduce Motion it
    /// cross-fades there instead.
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
      settle(zooming, to: target, speed: .zero, fades: marks.reduceMotion)
    }

    /// ⌘+ while watching zooms in a step, beside the menu's ⌘=; while controlling it is the Mac's.
    override var keyCommands: [UIKeyCommand]? {
      guard pane?.input.controlling == false else {
        return nil
      }
      let zoomIn = UIKeyCommand(input: "+", modifierFlags: .command, action: #selector(zoomInPressed))
      zoomIn.wantsPriorityOverSystemBehavior = true
      return [zoomIn]
    }

    @objc private func zoomInPressed() {
      step(in: true)
    }

    /// A step in or out of the zoom's steps, about the middle of what shows.
    ///
    /// - Parameter zoomingIn: Whether in, else out.
    /// - Returns: Whether it zooms.
    @discardableResult
    func step(in zoomingIn: Bool) -> Bool {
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
    @discardableResult
    func zoomInMiddle(to target: StageZoom) -> Bool {
      guard window != nil, zooming == nil, layout != nil, pane?.fit != nil, pane?.shape != nil else {
        return false
      }
      zoom(to: target, about: CGPoint(x: uncovered.midX, y: uncovered.midY))
      return true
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

    /// A finger landed: a settle under way stops where it is, and is the zoom from there, so what the finger does
    /// next starts from what shows.
    func catchZoom() {
      guard let zooming, zooming.settling, settling != nil, let pane, let fit = pane.fit else {
        return
      }
      settling = nil
      takeOver()
      let scale = canvas.transform.a
      let picture = canvas.frame.size
      let now = scroller.contentOffset
      let part = ShownPart(offset: CGPoint(x: now.x, y: now.y + coverTop), room: uncovered.size, picture: picture)
      self.zooming = nil
      zoomFrames.stop()
      pane.zoomed(to: StageZoom(zooming.laidOut * scale, fit: fit), middle: part.middle)
      shown = (pane.zoom, pane.shape, pane.points)
      setNeedsLayout()
      layoutIfNeeded()
    }

    /// Stops any zoom under way at once and forgets it, as the visit ends or another display shows; nothing it was to
    /// do at its end is done.
    func stopZoom() {
      guard zooming != nil else {
        return
      }
      endZoomMark()
      settling = nil
      zooming = nil
      zoomFrames.stop()
      pane?.zoomStopped()
      marks.keepSize(under: 1)
      setNeedsLayout()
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
      zoomMark = Log.signposter.beginInterval("Zoom")
      zoomFrames.start()
      pane.zoomBegan()
    }

    private func moveZoom(_ spread: CGFloat, about point: CGPoint) {
      guard var zooming, !zooming.settling, let pane, let fit = pane.fit else {
        return
      }
      let moved = Log.signposter.beginInterval("Zoom move")
      defer {
        Log.signposter.endInterval("Zoom move", moved)
      }
      let shown = StageZoom.shown(zooming.asked(at: spread), fit: fit, gives: !marks.reduceMotion)
      zooming.shown = shown
      zooming.at = trackpadPointer == nil ? point : zooming.at
      self.zooming = zooming
      if tick.shows(shown, least: fit, most: StageZoom.top(fit: fit)), pane.haptics() {
        pressFeel.impactOccurred()
      }
      if shown > fit, !zooming.tookRoom {
        takeRoom(for: shown)
        zooming.tookRoom = true
        self.zooming = zooming
      }
      show(zooming)
    }

    // A zoom by the fingers went past Fit: the picture shows in the whole room at once, as at any zoom past Fit, the
    // scroll view standing there once, without the window laying anything out; the window follows as it settles.
    private func takeRoom(for shown: CGFloat) {
      guard let room = pane?.stands(at: .zoomed(shown))?.frame, scroller.frame != room else {
        return
      }
      scroller.frame = room
      scroller.layoutIfNeeded()
    }

    // The zoom as a transform shows it becomes the scroll view's own, as it shows now: its zoom and scroll take over
    // from the transform of what the picture's view holds, as a finger lands on a settle and catches it there.
    private func takeOver() {
      let transform = CATransform3DGetAffineTransform(canvas.layer.sublayerTransform)
      guard transform != .identity else {
        return
      }
      let offset = PinchTransform.offset(of: transform, scrolled: scroller.bounds.origin, size: canvas.bounds.size)
      UIView.performWithoutAnimation {
        canvas.layer.sublayerTransform = CATransform3DIdentity
        scroller.zoomScale = transform.a
        scroller.contentOffset = offset
      }
    }

    private func endZoom(speed: CGFloat) {
      guard let zooming, !zooming.settling else {
        return
      }
      guard let fit = pane?.fit else {
        stopZoom()
        return
      }
      let landing = StageZoom.landing(zooming.shown, speed: marks.reduceMotion ? .zero : speed, fit: fit)
      settle(zooming, to: landing, speed: speed, fades: false)
    }

    // A zoom let go, or asked for, comes to rest at `landing`, in the room that zoom will have: the Mac is asked at
    // once for what will show there, and the window takes the zoom on the settle's own spring, so the card and what it
    // draws over the picture, as the control note, travel with it. The picture settles there on that spring as the
    // fingers moved it, a transform of what is drawn stepped each refresh with the ring round what shows, or
    // cross-fades, then is laid out again in true points.
    private func settle(_ zooming: StagePinch, to landing: StageZoom, speed: CGFloat, fades: Bool) {
      guard let pane, let fit = pane.fit else {
        stopZoom()
        return
      }
      let target = landing.value(fit: fit)
      let stands = pane.stands(at: landing) ?? (scroller.frame, uncovered.size)
      let rest = StageLayout(
        room: stands.frame.size,
        zoom: landing == .fit ? nil : target,
        display: pane.shape,
        points: pane.points,
        nativeScale: nativeScale
      )
      endZoomMark()
      // Where the picture shows now, on the stage, before the scroll view takes the room it will rest in.
      let size = canvas.bounds.size
      let now = CATransform3DGetAffineTransform(canvas.layer.sublayerTransform)
      let nowOffset = PinchTransform.offset(of: now, scrolled: scroller.bounds.origin, size: size)
      let shows = CGPoint(x: scroller.frame.minX - nowOffset.x, y: scroller.frame.minY - nowOffset.y)
      var zooming = zooming
      zooming.settling = true
      let from = zooming.shown
      zooming.shown = target
      self.zooming = zooming
      if landing != .fit {
        takeRoom(for: target)
      }
      let scale = zooming.scale(for: target)
      let anchored = offset(zooming, scale: scale, in: stands.frame, shown: stands.shown)
      let resting = rest.offset(anchored, room: stands.shown)
      let part = ShownPart(offset: resting, room: stands.shown, picture: rest.size)
      pane.shows(landing == .fit ? nil : part.rect, pixels: rest.viewport, zoom: landing == .fit ? nil : target)
      withAnimation(fades ? nil : .spring(duration: Motion.zoomSettle, bounce: .zero)) {
        pane.zoomed(to: landing, middle: part.middle)
      }
      let frame = scroller.frame
      let motion = ZoomSettle(
        fromScale: now.a,
        toScale: scale,
        fromOffset: CGPoint(x: frame.minX - shows.x, y: frame.minY - shows.y),
        toOffset: CGPoint(
          x: resting.x + frame.minX - stands.frame.minX,
          y: resting.y + frame.minY - stands.frame.minY
        ),
        speed: Self.settleSpeed(speed, from: from, to: target),
        response: Motion.zoomSettle
      )
      let rests = { [weak self] in
        guard let self else {
          return
        }
        settling = nil
        scroller.frame = stands.frame
        canvas.layer.sublayerTransform = CATransform3DIdentity
        scroller.zoomScale = scale
        scroller.contentOffset = resting
        standShown(shownFrame(scale: scale, offset: resting, in: stands.frame))
        self.zooming = nil
        zoomFrames.stop()
        stand(at: stands.frame)
        if let pane = self.pane {
          shown = (pane.zoom, pane.shape, pane.points)
        }
        setNeedsLayout()
        layoutIfNeeded()
      }
      guard from > 0, target > 0, from != target else {
        rests()
        return
      }
      // With Reduce Motion the picture fades to its new place rather than growing there.
      guard !fades else {
        UIView.transition(with: self, duration: Motion.crossFade, options: .transitionCrossDissolve) {
          rests()
        }
        return
      }
      show(motion.step(at: .zero))
      settling = (motion, CACurrentMediaTime(), rests)
    }

    /// Steps the settle under way to a refresh: the picture shows where the spring has carried it then, and once it is
    /// at rest the zoom ends there.
    ///
    /// - Parameter link: The refresh.
    func stepSettle(_ link: CADisplayLink) {
      guard let settling else {
        return
      }
      let step = settling.motion.step(at: link.targetTimestamp - settling.began)
      guard !step.rests else {
        settling.rests()
        return
      }
      show(step)
    }

    // Shows a settle's step: what the picture's view holds transformed, and the ring round what shows.
    private func show(_ step: (scale: CGFloat, offset: CGPoint, rests: Bool)) {
      canvas.layer.sublayerTransform = CATransform3DMakeAffineTransform(
        PinchTransform.transform(
          scale: step.scale,
          offset: step.offset,
          scrolled: scroller.bounds.origin,
          size: canvas.bounds.size
        )
      )
      marks.keepSize(under: step.scale)
      standShown(shownFrame(scale: step.scale, offset: step.offset, in: scroller.frame))
    }

    // How fast a settle starts, as a share of its way a second: the speed it is let go at, in the log of the zoom,
    // held as a spring with no bounce takes it (``SpringSpeed``).
    private static func settleSpeed(_ speed: CGFloat, from: CGFloat, to: CGFloat) -> CGFloat {
      guard from > 0, to > 0, from != to else {
        return .zero
      }
      let start = SpringSpeed.start(speed, from: log(from), to: log(to), response: Motion.zoomSettle)
      return start / (log(to) - log(from))
    }

    // The trace's mark of the zoom's moves ends, at its let go or as it stops.
    private func endZoomMark() {
      if let zoomMark {
        Log.signposter.endInterval("Zoom", zoomMark)
        self.zoomMark = nil
      }
    }

    // Where the scroll view scrolls to show a zoom at `scale`, standing at `frame` on the stage with `shown` of it
    // uncovered (``StagePinch/offset(scale:picture:room:at:)``).
    private func offset(_ zooming: StagePinch, scale: CGFloat, in frame: CGRect, shown: CGSize) -> CGPoint {
      let at = CGPoint(x: zooming.at.x - frame.minX, y: zooming.at.y - frame.minY - coverTop)
      let offset = zooming.offset(scale: scale, picture: canvas.bounds.size, room: shown, at: at)
      return CGPoint(x: offset.x, y: offset.y - coverTop)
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
