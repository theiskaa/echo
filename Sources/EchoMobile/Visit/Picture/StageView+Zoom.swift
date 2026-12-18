#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import SwiftUI
  import UIKit
  import os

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
        if zooming.isIdle, beginZoom(about: landed) != nil {
          let travel = CGPoint(x: point.x - landed.x, y: point.y - landed.y)
          let left = PinchCatchUp(
            spread: since?.spread ?? pinch.scale,
            travel: travel,
            speed: speed,
            at: pane?.refreshTime() ?? .zero,
            lengths: Motion.pinchCatchUp
          )
          // With Reduce Motion it shows all they did at once.
          asked = (landed, 1, landed, .zero, marks.reduceMotion ? nil : left)
        }
        follow(since?.spread ?? pinch.scale, about: point, speed: speed)
      case .ended:
        endZoom(speed: speed)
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
      guard case .following(var pinch) = zooming else {
        return
      }
      pane?.pinchEnds()
      guard let fit = pane?.fit else {
        stopZoom()
        return
      }
      let speed = PictureZoom.shownSpeed(asked?.speed ?? .zero, shown: pinch.shown, fit: fit)
      if trackpadPointer == nil, let landed = asked?.landed {
        pinch.at = landed
      }
      settle(pinch, to: PictureZoom(pinch.from, fit: fit), speed: speed, fades: false, by: .hand, givesBack: true)
    }

    // The fingers ask for `spread`, counted from their landing, about `point`, moving at `speed`, in log a second: the
    // picture shows it, less what it has still to catch up of what they did before it was let through.
    private func follow(_ spread: CGFloat, about point: CGPoint, speed: CGFloat) {
      guard let asked else {
        moveZoom(spread, about: point)
        return
      }
      self.asked = (asked.landed, spread, point, speed, asked.left)
      let now = pane?.refreshTime() ?? .zero
      guard let left = asked.left, !left.done(at: now) else {
        self.asked?.left = nil
        moveZoom(spread, about: point)
        return
      }
      let held = left.held(at: now)
      moveZoom(spread / held.spread, about: CGPoint(x: point.x - held.travel.x, y: point.y - held.travel.y))
    }

    /// A refresh while a zoom is under way: a pinch still catching up shows more of what its fingers asked for, and a
    /// settle steps on.
    ///
    /// - Parameter link: The refresh.
    func stepZoom(_ link: CADisplayLink) {
      if case .following = zooming, let asked, asked.left != nil {
        follow(asked.spread, about: asked.at, speed: asked.speed)
        return
      }
      stepSettle(link)
    }

    /// A trackpad's or mouse's scroll with ⌘ while watching zooms the picture about the pointer, as a pinch does:
    /// ``PictureZoom/scrollStep`` points of scroll zoom by a quarter, up zooming in.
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
      case .changed:
        scrollSpread *= PictureZoom.scrolled(scrolled)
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
    /// - Parameter pinch: The zoom.
    func show(_ pinch: PicturePinch) {
      let scale = pinch.scale(for: pinch.shown)
      let offset = pinch.offset(
        scale: scale,
        picture: canvas.bounds.size,
        in: scroller.frame,
        shown: uncovered.size,
        coverTop: coverTop
      )
      show(scale: scale, offset: offset, by: .hand)
    }

    /// Shows the picture's view at `scale` as if scrolled to `offset`: on what it holds, so neither the view nor the
    /// scroll view sees it change; the drawn pointer keeps its size, the ring and the card stand round what shows, and
    /// the zoom hint follows a zoom by hand.
    ///
    /// - Parameters:
    ///   - scale: The scale of the picture's view as laid out.
    ///   - offset: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What zooms it.
    func show(scale: CGFloat, offset: CGPoint, by mover: ZoomHint.Mover) {
      let transform = PinchTransform.transform(
        scale: scale,
        offset: offset,
        scrolled: scroller.bounds.origin,
        size: canvas.bounds.size
      )
      canvas.layer.sublayerTransform = CATransform3DMakeAffineTransform(transform)
      marks.keepSize(under: scale)
      standShown(shownFrame(scale: scale, offset: offset, in: scroller.frame))
      hintFollows(scale: scale, offset: offset, by: mover)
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
      zoom(to: PictureZoom.doubleTap(from: pane.zoom, fit: fit), about: point)
    }

    /// Zooms to `target` on the settle spring, as no finger drives it, while the stage is in a window and laid out at
    /// a known display, and says what it did (``StageZoomAnswer``). At rest it zooms from what shows; a settle under
    /// way is sent on to `target` from where it shows, at the speed it has; a zoom that fingers move is theirs, and
    /// nothing is done. It comes to rest about `point`, or with `middle` in the middle of what shows. With Reduce
    /// Motion it cross-fades there instead.
    ///
    /// - Parameters:
    ///   - target: The zoom.
    ///   - point: What stays where it is, on the stage; nil for the pointer where one shows over the picture, else
    ///     the middle of what shows.
    ///   - middle: The middle of what shows there, as shares of the display; nil to rest about `point`.
    ///   - mover: What zooms it, for the zoom hint.
    /// - Returns: What the stage did.
    @discardableResult
    func zoom(
      to target: PictureZoom,
      about point: CGPoint? = nil,
      middle: CGPoint? = nil,
      by mover: ZoomHint.Mover = .hand
    ) -> StageZoomAnswer {
      guard window != nil, layout != nil, let pane, pane.fit != nil, pane.shape != nil else {
        return .noStage
      }
      let centre = CGPoint(x: uncovered.midX, y: uncovered.midY)
      let about = point ?? pointerAt.flatMap { uncovered.contains($0) ? $0 : nil } ?? centre
      let from: (pinch: PicturePinch?, speed: CGFloat, drift: CGPoint?)
      switch zooming {
      case .following:
        return .held
      case .settling:
        let now = pane.refreshTime()
        from = (pinch(about: about), zooming.speed(at: now), zooming.drift(at: now))
      case .idle:
        from = (beginZoom(about: about), .zero, nil)
      }
      guard let pinch = from.pinch else {
        return .noStage
      }
      settle(
        pinch,
        to: target,
        speed: from.speed,
        drift: from.drift,
        fades: marks.reduceMotion,
        middle: middle,
        by: mover
      )
      return .zooms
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
      pane?.step(in: true)
    }

    /// VoiceOver's ways to zoom: Zoom In and Zoom Out a step, Fit and Actual size, each as a key would, named as the
    /// zoom hint names those zooms.
    ///
    /// - Parameter fit: Fit's name.
    /// - Returns: The actions.
    func zoomActions(fit: String) -> [UIAccessibilityCustomAction] {
      [
        UIAccessibilityCustomAction(name: MobileWords.zoomIn) { [weak self] _ in self?.pane?.step(in: true) ?? false },
        UIAccessibilityCustomAction(name: MobileWords.zoomOut) { [weak self] _ in
          self?.pane?.step(in: false) ?? false
        },
        UIAccessibilityCustomAction(name: fit) { [weak self] _ in self?.zoom(to: .fit) == .zooms },
        UIAccessibilityCustomAction(name: MobileWords.actualSize) { [weak self] _ in
          self?.zoom(to: .zoomed(1)) == .zooms
        },
      ]
    }

    /// What VoiceOver says of the stage as it reads it: where the visit stands, the zoom as the hint says it, and past
    /// Fit where the view's middle stands on the display.
    override var accessibilityValue: String? {
      get {
        guard let pane, let chrome = pane.chrome else {
          return nil
        }
        let part = layout.flatMap { shownPart($0) }
        let middle = part.map { CGPoint(x: $0.midX, y: $0.midY) }
        return MobileWords.stageValue(chrome, zoom: pane.zoom, fit: pane.fit, middle: middle)
      }
      set {
        super.accessibilityValue = newValue
      }
    }

    /// VoiceOver's actions on the stage: while the person controls the Mac, Right Click at the pointer, as the pad's
    /// corner and a hold do, and on the trackpad Start Drag there, or Drop while it holds; its ways to zoom; and while
    /// zoomed past Fit, its ways to move the view.
    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
      get {
        let zoomed = layout.map { !$0.fits } ?? false
        let controlling = pane?.input.controlling == true
        let drag = pane?.input.padIsLive == true ? [pane?.input.padHolds == true ? dropAction : startDragAction] : []
        return (controlling ? [rightClickAction] + drag : []) + zoomActions + (zoomed ? moveActions : [])
      }
      set {
        super.accessibilityCustomActions = newValue
      }
    }

    /// Right Click, as VoiceOver asks: a right click where the Mac's pointer was last sent.
    ///
    /// - Returns: Whether it clicked; not while watching.
    @discardableResult
    func rightClickAtPointer() -> Bool {
      guard let input = pane?.input else {
        return false
      }
      let size = canvas.bounds.size
      let time = Duration.seconds(CACurrentMediaTime())
      return input.tap(Click.secondary, at: input.pointerPoint(in: size), in: size, time: time, fingers: false) != nil
    }

    /// VoiceOver's ways to move the view while zoomed: up, down, left and right, each by most of what shows.
    ///
    /// - Returns: The actions.
    func viewMoves() -> [UIAccessibilityCustomAction] {
      let moves = [
        (MobileWords.moveViewUp, CGVector(dx: .zero, dy: -1)),
        (MobileWords.moveViewDown, CGVector(dx: .zero, dy: 1)),
        (MobileWords.moveViewLeft, CGVector(dx: -1, dy: .zero)),
        (MobileWords.moveViewRight, CGVector(dx: 1, dy: .zero)),
      ]
      return moves.map { name, way in
        UIAccessibilityCustomAction(name: name) { [weak self] _ in self?.moveView(way) ?? false }
      }
    }

    /// Moves the zoomed view by most of what shows, `way`, as VoiceOver asks, and says where it shows now.
    ///
    /// - Parameter way: Which way, as a unit step across or down.
    /// - Returns: Whether it moved; not at Fit, nor at the display's edge that way.
    @discardableResult
    func moveView(_ way: CGVector) -> Bool {
      guard zooming.isIdle, let layout, !layout.fits else {
        return false
      }
      let now = scroller.contentOffset
      let room = uncovered.size
      let step = CGPoint(x: room.width * way.dx * Self.moveShare, y: room.height * way.dy * Self.moveShare)
      guard moveByHand(to: layout.offset(CGPoint(x: now.x + step.x, y: now.y + step.y), room: room)) else {
        return false
      }
      if let said = accessibilityValue {
        AccessibilityNotification.PageScrolled(said)
          .post()
      }
      return true
    }

    /// Moves the zoomed view straight to `middle`, as shares of the display, in the middle of what shows, as a drag in
    /// the map asks at the zoom that shows. The finger is still down: what shows is the part wanted, asked once it
    /// rests or lifts (``moves(to:heading:live:)``).
    ///
    /// - Parameter middle: The place.
    /// - Returns: Whether it could: not at Fit, nor while a zoom moves the view.
    func jump(to middle: CGPoint) -> Bool {
      guard zooming.isIdle, let layout, !layout.fits else {
        return false
      }
      let room = uncovered.size
      let offset = layout.offset(ShownPart.offset(middle: middle, room: room, picture: layout.size), room: room)
      if moveByHand(to: offset, resting: false) {
        pane?.panMoved()
      }
      return true
    }

    // The person moved the view to `offset`, by the map or VoiceOver: it is theirs, so the caret isn't followed until
    // they type, and Trackpad mode's pointer comes into sight with it. Where it rests there, the Mac is asked once for
    // what shows; otherwise it is the part wanted while the view moves on.
    @discardableResult
    private func moveByHand(to offset: CGPoint, resting: Bool = true) -> Bool {
      guard offset != scroller.contentOffset else {
        return false
      }
      let from = scroller.contentOffset
      stopFollowing()
      pane?.movedByHand(to: nil)
      padViewMoved()
      scroll(to: offset, by: .hand)
      if resting {
        rests(at: offset)
      } else {
        moves(to: offset, heading: Self.way(CGVector(dx: offset.x - from.x, dy: offset.y - from.y)))
      }
      keepPointerInSight()
      return true
    }

    // How much of what shows a move by VoiceOver goes, leaving a little of what showed in sight to keep one's place.
    private static let moveShare: CGFloat = 0.8

    /// A finger landed: a settle under way stops where it is, and is the zoom from there, so what the finger does
    /// next starts from what shows, the picture standing where it shows; a pinch being given back goes back at once.
    func catchZoom() {
      guard case .settling(let landed, _, _, let mover) = zooming, let pane, let fit = pane.fit, let shown = shownNow
      else {
        return
      }
      guard !givingBack else {
        rest(at: landed, by: mover)
        return
      }
      // Where the transform shows the picture now, which it is laid out at in true points.
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * shown.scale, height: size.height * shown.scale)
      let offset = CGPoint(x: scroller.frame.minX - shown.origin.x, y: scroller.frame.minY - shown.origin.y + coverTop)
      let part = ShownPart(offset: offset, room: uncovered.size, picture: picture)
      endZoom()
      pane.zoomed(to: PictureZoom(shown.zoom, fit: fit), middle: part.middle)
      noteShown()
      setNeedsLayout()
      layoutIfNeeded()
      // The middle alone may stand a picture shorter than what shows elsewhere down it: it stays where it showed.
      if let layout, !layout.fits {
        let held = CGPoint(x: scroller.frame.minX - shown.origin.x, y: scroller.frame.minY - shown.origin.y)
        scroller.contentOffset = layout.offset(held, room: uncovered.size)
        rests(at: scroller.contentOffset)
      }
    }

    /// Stops any zoom under way at once and forgets it, as the visit ends or another display shows; nothing it was to
    /// do at its end is done.
    func stopZoom() {
      guard !zooming.isIdle else {
        return
      }
      endZoomMark()
      endZoom()
      marks.keepSize(under: 1)
      setNeedsLayout()
    }

    // How the picture shows now, through the transform a zoom under way shows it by: the scale of its view as laid
    // out, the zoom that is, in screen points for each of the Mac's points, and where its top left stands on the
    // stage. Nil until the picture is laid out at a known display.
    private var shownNow: (scale: CGFloat, zoom: CGFloat, origin: CGPoint)? {
      guard let points = pane?.points, points.width > 0, canvas.bounds.width > 0, canvas.bounds.height > 0 else {
        return nil
      }
      let size = canvas.bounds.size
      let transform = CATransform3DGetAffineTransform(canvas.layer.sublayerTransform)
      let offset = PinchTransform.offset(of: transform, scrolled: scroller.bounds.origin, size: size)
      return (
        transform.a,
        size.width / points.width * transform.a,
        CGPoint(x: scroller.frame.minX - offset.x, y: scroller.frame.minY - offset.y)
      )
    }

    // A zoom from what shows now, holding the point of the picture under `point` of the stage, or under Trackpad
    // mode's pointer where that shows.
    private func pinch(about point: CGPoint) -> PicturePinch? {
      guard let pane, let fit = pane.fit, let shown = shownNow else {
        return nil
      }
      let size = canvas.bounds.size
      let anchor = trackpadPointer ?? point
      // At rest it begins at the pane's zoom, which the layout's whole pixels may round a little from.
      let from = zooming.isIdle ? pane.zoomed ?? fit : shown.zoom
      return PicturePinch(
        anchor: CGPoint(
          x: (anchor.x - shown.origin.x) / (size.width * shown.scale),
          y: (anchor.y - shown.origin.y) / (size.height * shown.scale)
        ),
        from: from,
        laidOut: shown.zoom / shown.scale,
        shown: from,
        at: anchor
      )
    }

    // A zoom begins from rest, to follow fingers or a trackpad about `point`: the view kept on the caret stops, the
    // picture's own pan ends, and the refreshes that step it start.
    @discardableResult
    private func beginZoom(about point: CGPoint) -> PicturePinch? {
      guard zooming.isIdle, let pinch = pinch(about: point) else {
        return nil
      }
      // The view kept on the caret stops: a trackpad's pinch or a scroll with ⌘ lands no finger that would stop it.
      stopFollowing()
      // The pinch moves the picture now.
      cancelPicturePan()
      zooming = .following(pinch)
      placeLayer()
      pane?.pinchBegins()
      tick = ZoomTick()
      zoomMark = Log.signposter.beginInterval("Zoom")
      zoomFrames.start(in: window?.windowScene)
      return pinch
    }

    private func moveZoom(_ spread: CGFloat, about point: CGPoint) {
      guard case .following(var pinch) = zooming, let pane, let fit = pane.fit else {
        return
      }
      let moved = Log.signposter.beginInterval("Zoom move")
      defer {
        Log.signposter.endInterval("Zoom move", moved)
      }
      let shown = PictureZoom.shown(pinch.asked(at: spread), fit: fit, gives: !marks.reduceMotion)
      pinch.shown = shown
      pane.livePinch.zoom = shown / fit
      pinch.at = trackpadPointer == nil ? point : pinch.at
      zooming = .following(pinch)
      if tick.shows(shown, least: fit, most: PictureZoom.top(fit: fit)) {
        pane.input.haptics.feel(.zoomStop)
      }
      if shown > fit {
        takeRoom(for: shown)
        zoomMoves(true)
      }
      show(pinch)
      pane.pinched(to: shown) { [weak self] value in
        self?.ahead(at: value)
      }
    }

    // What shows where the pinch under way reaches `value` from where it holds, past Fit and short of the most, and the
    // pixels all of the display takes there; nil once no pinch is under way, or at Fit.
    private func ahead(at value: CGFloat) -> (part: CGRect, pixels: CGSize)? {
      guard case .following(let pinch) = zooming, let fit = pane?.fit else {
        return nil
      }
      let target = min(value, PictureZoom.top(fit: fit))
      guard target > fit else {
        return nil
      }
      let (stands, laid) = laidOut(at: .zoomed(target), target: target)
      let landed = ZoomLanding(
        pinch,
        at: target,
        stands: stands,
        scroll: laid.scroll,
        picture: canvas.bounds.size,
        coverTop: coverTop,
        middle: nil
      )
      return (landed.part.rect, laid.viewport)
    }

    // A zoom went past Fit: the scroll view, which cuts the picture to what shows, stands in the whole room at once, as
    // at any zoom past Fit, so the growing picture isn't cut to its frame at Fit; the window lays nothing out for it,
    // and follows as the zoom settles.
    private func takeRoom(for shown: CGFloat) {
      guard let room = pane?.stands(at: .zoomed(shown))?.frame, scroller.frame != room else {
        return
      }
      scroller.frame = room
      scroller.layoutIfNeeded()
    }

    private func endZoom(speed: CGFloat) {
      guard case .following(var pinch) = zooming else {
        return
      }
      pane?.pinchEnds()
      guard let fit = pane?.fit else {
        stopZoom()
        return
      }
      // Let go before it caught up, it lands from all the fingers asked for, about where they are, its spring starting
      // from what shows.
      if let asked, asked.left != nil {
        pinch.shown = PictureZoom.shown(pinch.asked(at: asked.spread), fit: fit, gives: !marks.reduceMotion)
        pinch.at = trackpadPointer == nil ? asked.at : pinch.at
      }
      // Past an end the picture showed moving slower than the fingers, by its give.
      let shows = marks.reduceMotion ? .zero : PictureZoom.shownSpeed(speed, shown: pinch.shown, fit: fit)
      let landing = PictureZoom.landing(pinch.shown, speed: shows, fit: fit)
      settle(pinch, to: landing, speed: shows, fades: false, by: .hand)
    }

    // A zoom let go, or asked for, comes to rest at `landing`, about its anchor, or with `middle`, as shares of the
    // display, in the middle of what shows, in the room that zoom will have, going on at the speed it has, its scale's
    // and, for a settle sent on, its offset's (`drift`), so nothing it moves stops or jumps: the Mac is asked at
    // once for what will show there, and the window takes the zoom on the settle's own spring, so the card and what it
    // draws over the picture, as the control note, travel with it. The picture settles there on that spring as the
    // fingers moved it, a transform of what is drawn stepped each refresh with the ring round what shows, or
    // cross-fades, then is laid out again in true points. A trackpad under the picture keeps following the pinch's
    // zoom as it settles, so the pad and the picture move as one. A zoom to type moves at once, on the spring Echo's
    // keyboard rises on, and asks the Mac only once the room the keyboard takes is known (``ZoomWaits``).
    private func settle(
      _ pinch: PicturePinch,
      to landing: PictureZoom,
      speed: CGFloat,
      drift: CGPoint? = nil,
      fades: Bool,
      middle: CGPoint? = nil,
      by mover: ZoomHint.Mover,
      givesBack: Bool = false
    ) {
      guard let pane, let fit = pane.fit, let shown = shownNow else {
        stopZoom()
        return
      }
      asked = nil
      givingBack = givesBack
      let target = landing.value(fit: fit)
      let (stands, laid) = laidOut(at: landing, target: target)
      endZoomMark()
      // Where the picture shows now was read before the scroll view takes the room it will rest in.
      if landing != .fit {
        takeRoom(for: target)
      }
      // A settle to Fit from past it shows the picture over the room under it at Fit till it rests.
      if landing != .fit || pinch.shown > fit {
        zoomMoves(true)
      }
      let landed = ZoomLanding(
        pinch,
        at: target,
        stands: stands,
        scroll: laid.scroll,
        picture: canvas.bounds.size,
        coverTop: coverTop,
        middle: middle
      )
      // A zoom to type moves on the spring Echo's keyboard rises on, however far; any other on the zoom's own, quicker
      // for a short way than a long one.
      let typing = mover == .typing
      let motion = landed.settle(
        from: shown.scale,
        showing: shown.origin,
        in: scroller.frame,
        speed: speed,
        drift: drift,
        response: typing ? Motion.typingSettle(keyboard: pane.keyboardTime) : Motion.zoomSettle,
        snap: typing ? nil : Motion.zoomSnap
      )
      let spring =
        typing ? Motion.typingSpring(keyboard: pane.keyboardTime) : Motion.zoomSettleSpring(motion.response)
      let now = pane.refreshTime()
      zooming = .settling(landed, motion, began: nil, by: mover)
      waits = .settling(
        at: now,
        typing: mover == .typing,
        roomComing: pane.keyboardRoomComing,
        pastFit: landing != .fit
      )
      let part = landed.part
      if waits.asksAtOnce {
        pane.shows(landing == .fit ? nil : part.rect, pixels: laid.viewport, zoom: landing == .fit ? nil : target)
      }
      withAnimation(fades ? nil : spring) {
        pane.zoomed(to: landing, middle: part.middle)
      }
      if mover == .hand, !givesBack {
        pane.movedByHand(to: target)
      }
      // Where nothing is left to move it rests at once.
      guard pinch.shown > 0, target > 0, !motion.step(at: .zero).rests else {
        rest(at: landed, by: mover)
        return
      }
      // With Reduce Motion the picture fades to its new place rather than growing there.
      guard !fades else {
        UIView.transition(with: self, duration: Motion.crossFade, options: .transitionCrossDissolve) {
          self.rest(at: landed, by: mover)
        }
        return
      }
      let first = motion.step(at: .zero)
      show(scale: first.scale, offset: first.offset, by: mover)
    }

    // A settle came to rest: the picture is laid out again in true points at the zoom it rests at, where its card
    // stands now, in the room as it is now, which may have changed as it settled, as when Echo's keyboard went while a
    // zoom to type went back to Fit; scrolled to where the settle left it. As the layout read the view before it
    // scrolled there, the Mac is asked again for what shows, the map and the hint say where it rests, as `mover` moved
    // it, and Trackpad mode's pointer comes back into sight.
    private func rest(at landed: ZoomLanding, by mover: ZoomHint.Mover) {
      endZoom()
      stand(at: pane?.standsNow ?? landed.frame)
      noteShown()
      setNeedsLayout()
      layoutIfNeeded()
      if let layout, !layout.fits {
        scroller.contentOffset = layout.offset(landed.offset, room: uncovered.size)
      }
      rests(at: scroller.contentOffset)
      hintFollows(scale: 1, offset: scroller.contentOffset, by: mover)
      keepPointerInSight()
      // The latest caret the Mac told is looked at again where the zoom to type rests: one already in sight there moves
      // nothing.
      if mover == .typing {
        pane?.lookAgainAtCaret()
      }
    }

    /// A zoom asked with a middle, as the zoom to type, that is settling comes to rest in the room as it is now, as
    /// Echo's keyboard, the keys row or the strip of typed text came or went over it: its middle in the middle of what
    /// shows there, and for the zoom to type the latest caret the Mac told kept in sight there and clear of Echo's
    /// keyboard floating over it (``ZoomLanding/keeping(_:scroll:clearOf:)``). It goes on from where the picture shows
    /// now at the speed it has, so nothing jumps, a zoom to type on the spring Echo's keyboard rises on as it last told
    /// it, and the Mac is asked for where it rests now, once the keyboard's room is known. A zoom to type back to Fit
    /// settles again for Fit in the room as it is now, from where it shows at the speed it has. A zoom let go by
    /// fingers, which rests about them, and any other settle to Fit go on as they were.
    func reaim() {
      guard case .settling(let landed, let motion, _, let mover) = zooming, let pane, let shown = shownNow else {
        return
      }
      if pane.zoom == .fit, mover == .typing, let pinch = pinch(about: CGPoint(x: uncovered.midX, y: uncovered.midY)) {
        let now = pane.refreshTime()
        settle(pinch, to: .fit, speed: zooming.speed(at: now), drift: zooming.drift(at: now), fades: false, by: mover)
        return
      }
      guard landed.middle != nil, pane.zoom != .fit else {
        return
      }
      let (stands, layout) = laidOut(at: pane.zoom, target: pane.zoomed ?? .zero)
      var landing = landed.moved(to: stands, scroll: layout.scroll)
      if mover == .typing, let caret = pane.followedCaret {
        landing = landing.keeping(
          caret,
          scroll: layout.scroll,
          clearOf: floatingOver(stands.frame.origin),
          look: .tokens
        )
      }
      guard landing != landed else {
        return
      }
      let now = pane.refreshTime()
      let onward = landing.settle(
        from: shown.scale,
        showing: shown.origin,
        in: scroller.frame,
        speed: zooming.speed(at: now),
        drift: zooming.drift(at: now),
        response: mover == .typing ? Motion.typingSettle(keyboard: pane.keyboardTime) : motion.response
      )
      zooming = .settling(landing, onward, began: nil, by: mover)
      pane.scrolled(to: landing.part.middle)
      if waits.reaimed(roomComing: pane.keyboardRoomComing) {
        ask(for: landing)
      }
    }

    // Where the scroll view stands on the stage at `zoom`, how much of it shows uncovered, and the picture as laid out
    // there at `target`, its size, in the room as it is now.
    private func laidOut(at zoom: PictureZoom, target: CGFloat) -> ((frame: CGRect, shown: CGSize), StageLayout) {
      let stands = pane?.stands(at: zoom) ?? (scroller.frame, uncovered.size)
      let layout = StageLayout(
        room: stands.frame.size,
        shown: stands.shown,
        zoom: zoom == .fit ? nil : target,
        display: pane?.shape,
        points: pane?.points,
        nativeScale: nativeScale
      )
      return (stands, layout)
    }

    /// The picture's size at Fit, in the room it has at Fit, which may differ from the room it has zoomed.
    var fitSize: CGSize {
      laidOut(at: .fit, target: 1).1.size
    }

    // The Mac is asked for what shows where a zoom past Fit, the pane's, comes to rest.
    private func ask(for landing: ZoomLanding) {
      guard let pane, let target = pane.zoomed else {
        return
      }
      let (_, layout) = laidOut(at: pane.zoom, target: target)
      pane.shows(landing.part.rect, pixels: layout.viewport, zoom: target)
    }

    /// Trackpad mode's pointer, while the person controls a zoomed picture, comes back into what shows once the view
    /// moved without it, or as control begins on a view moved while watching (``PointerPush/kept(_:in:)``), and the
    /// Mac's pointer with it.
    func keepPointerInSight() {
      guard let input = pane?.input, input.controlling, input.touchMode == .trackpad, let layout, !layout.fits else {
        return
      }
      let size = canvas.bounds.size
      let pointer = convert(input.pointerPoint(in: size), from: canvas)
      guard let kept = PointerPush.kept(pointer, in: uncovered) else {
        return
      }
      let point = convert(kept, to: canvas)
      input.pointerGlided(to: point, in: size)
      if marks.showsPointer {
        marks.showPointer(at: point)
      }
    }

    /// Steps the settle under way to a refresh: the picture shows where the spring has carried it then, and once it is
    /// at rest the zoom ends there.
    ///
    /// - Parameter link: The refresh.
    func stepSettle(_ link: CADisplayLink) {
      stepSettle(at: link.targetTimestamp, after: link.timestamp)
    }

    /// Steps the settle under way to the refresh shown at `time`, on the refreshes' clock, in seconds; a settle no
    /// refresh has stepped yet begins at `last`, the refresh before, so its first step shows one refresh of its way,
    /// however long the work as it was asked for took. A zoom to type that waits to ask the Mac asks once the room
    /// Echo's keyboard takes has come. A trackpad that follows a pinch follows its zoom at each step.
    ///
    /// - Parameters:
    ///   - time: When the refresh shows.
    ///   - last: When the refresh before it showed.
    func stepSettle(at time: CFTimeInterval, after last: CFTimeInterval) {
      guard case .settling(let landed, let motion, let began, let mover) = zooming else {
        return
      }
      if waits.step(at: time, roomComing: pane?.keyboardRoomComing == true) {
        ask(for: landed)
      }
      let start = began ?? last
      zooming = .settling(landed, motion, began: start, by: mover)
      let step = motion.step(at: time - start)
      guard !step.rests else {
        rest(at: landed, by: mover)
        return
      }
      show(scale: step.scale, offset: step.offset, by: mover)
      if let pane, pane.livePinch.zoom != nil, let fit = pane.fit, fit > 0, let shown = shownNow {
        pane.livePinch.zoom = shown.zoom / fit
      }
    }

    // The zoom under way ends where the picture shows now: what it waited for, its refreshes and the trackpad's
    // following of a pinch end with it, and the window is told the picture no longer moves.
    private func endZoom() {
      pane?.pinchEnds()
      waits = .none
      zooming = .idle
      asked = nil
      givingBack = false
      zoomFrames.stop()
      pane?.livePinch.zoom = nil
      zoomMoves(false)
    }

    // The window is told whether a zoom past Fit moves the picture, so what it stands in the room under the picture at
    // Fit fades as the picture grows over it, and back as it rests at Fit again.
    private func zoomMoves(_ moves: Bool) {
      guard let pane, pane.zoomMoves != moves else {
        return
      }
      withAnimation(Motion.strong(Motion.crossFade)) {
        pane.zoom(moves: moves)
      }
    }

    // The trace's mark of the zoom's moves ends, at its let go or as it stops.
    private func endZoomMark() {
      if let zoomMark {
        Log.signposter.endInterval("Zoom", zoomMark)
        self.zoomMark = nil
      }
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
