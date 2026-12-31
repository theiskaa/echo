#if os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI
  import UIKit

  /// A zoom let go, or asked for, settling onto where it comes to rest, whatever the room does meanwhile.
  extension StageView {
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
      case .settling(let settle):
        let now = settle.velocity(at: pane.refreshTime())
        from = (pinch(about: about), now.speed, now.drift)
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

    /// A finger landed: a settle under way stops where it is, and is the zoom from there, so what the finger does
    /// next starts from what shows, the picture standing where it shows; a pinch being given back goes back at once.
    func catchZoom() {
      guard case .settling(let settle) = zooming, let pane, let fit = pane.fit, let shown = shownNow else {
        return
      }
      guard !settle.givesBack else {
        rest(at: settle.landing, by: settle.mover)
        return
      }
      // Where the transform shows the picture now, which it is laid out at in true points.
      let size = canvas.bounds.size
      let picture = CGSize(width: size.width * shown.scale, height: size.height * shown.scale)
      let offset = CGPoint(x: scroller.frame.minX - shown.origin.x, y: scroller.frame.minY - shown.origin.y + coverTop)
      let part = ShownPart(offset: offset, room: uncovered.size, picture: picture)
      endZoom()
      pane.zoomed(to: PictureZoom(shown.zoom, fit: fit), middle: part.middle)
      // Caught on its way to Fit it stands in the room past Fit again before it is laid out, not in Fit's frame.
      stand(at: pane.standsNow)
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

    /// A zoom let go, or asked for, comes to rest at `landing`, about its anchor, or with `middle`, as shares of the
    /// display, in the middle of what shows, in the room that zoom will have, going on at the speed it has, its scale's
    /// and, for a settle sent on, its offset's (`drift`), so nothing it moves stops or jumps: the Mac is asked at
    /// once for what will show there, and the window takes the zoom on the settle's own spring, so the card and what it
    /// draws over the picture, as the control note, travel with it. The picture settles there on that spring as the
    /// fingers moved it, a transform of what is drawn stepped each refresh with the ring round what shows, or
    /// cross-fades, then is laid out again in true points. A trackpad under the picture keeps following the pinch's
    /// zoom as it settles, so the pad and the picture move as one. A zoom to type moves at once, on the spring Echo's
    /// keyboard rises on, and asks the Mac only once the room the keyboard takes is known (``ZoomWaits``).
    func settle(
      _ pinch: PicturePinch,
      to asked: PictureZoom,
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
      let landing = pane.allowed(asked)
      let target = landing.value(fit: fit)
      let (stands, laid) = laidOut(at: landing, target: target)
      endZoomMark()
      var cut = zooming.settle?.cut
      // Where the picture shows now was read before the scroll view takes the room it will rest in: at once, or with a
      // cut under way, which goes on there.
      if landing != .fit, cut == nil {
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
        in: landing == .fit ? scroller.frame : stands.frame,
        speed: speed,
        drift: drift,
        response: typing ? Motion.typingSettle(keyboard: pane.keyboardTime) : Motion.zoomSettle,
        snap: typing ? nil : Motion.zoomSnap
      )
      if landing != .fit, cut != nil {
        cut = self.cut(shown, to: stands.frame, response: motion.response, after: cut)
      }
      let spring =
        typing ? Motion.typingSpring(keyboard: pane.keyboardTime) : Motion.zoomSettleSpring(motion.response)
      let waits = ZoomWaits.settling(
        at: pane.refreshTime(),
        typing: typing,
        roomComing: pane.keyboardRoomComing,
        pastFit: landing != .fit
      )
      let settle = StageSettle(
        to: landed,
        at: landing,
        on: motion,
        by: mover,
        waits: waits,
        cut: cut,
        givesBack: givesBack
      )
      zooming = .settling(settle)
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
      guard pinch.shown > 0, target > 0, !settle.start.rests else {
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
      let first = settle.start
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
      // The latest caret the Mac told is looked at again where the zoom to type, or to a window, rests, as Echo's
      // keyboard may have come meanwhile: one already in sight there moves nothing.
      if mover != .hand {
        pane?.lookAgainAtCaret()
      }
    }

    /// A zoom asked with a middle, as the zoom to type, that is settling comes to rest in the room as it is now, as
    /// Echo's keyboard, the keys row or the strip of typed text came or went over it: its middle in the middle of what
    /// shows there, and for the zoom to type the latest caret the Mac told kept in sight there and clear of Echo's
    /// keyboard floating over it (``ZoomLanding/keeping(_:scroll:clearOf:look:)``). It goes on from where the picture
    /// shows now at the speed it has, so nothing jumps, a zoom to type on the spring Echo's keyboard rises on as it
    /// last told it, and the Mac is asked for where it rests now, once the keyboard's room is known. What shows is cut
    /// to that room step by step with the zoom (``ZoomCut``), so the picture covers no more than the top edge of the
    /// trackpad under it, for a moment, as the two move. A zoom to type back to Fit settles again for Fit in the room
    /// as it is now, from where it shows at the speed it has. One to a window whose zoom changed with the room is over,
    /// and the picture lays out at it. A zoom let go by fingers, which rests about them, and any
    /// other settle to Fit go on as they were.
    func reaim() {
      guard case .settling(var under) = zooming, let pane, let shown = shownNow else {
        return
      }
      let (landed, mover) = (under.landing, under.mover)
      // Turned or folded on its way to a window, whose zoom is another in the room there now: it stands there at once.
      guard mover != .window || pane.zoom == under.zoom else {
        stopZoom()
        return
      }
      if pane.zoom == .fit, mover == .typing, let pinch = pinch(about: CGPoint(x: uncovered.midX, y: uncovered.midY)) {
        let now = under.velocity(at: pane.refreshTime())
        settle(pinch, to: .fit, speed: now.speed, drift: now.drift, fades: false, by: mover)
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
      let now = under.velocity(at: pane.refreshTime())
      let onward = landing.settle(
        from: shown.scale,
        showing: shown.origin,
        in: landing.frame,
        speed: now.speed,
        drift: now.drift,
        response: mover == .typing ? Motion.typingSettle(keyboard: pane.keyboardTime) : under.motion.response
      )
      let cut = self.cut(shown, to: landing.frame, response: onward.response, after: under.cut)
      under.aim(at: landing, on: onward, cut: cut)
      let asks = under.waits.reaimed(roomComing: pane.keyboardRoomComing)
      zooming = .settling(under)
      pane.scrolled(to: landing.part.middle)
      if asks {
        ask(for: landing)
      }
    }

    // The room a zoom under way comes to rest in changed: what shows of the picture, which stands as `shown` now, goes
    // on to end at the new room's foot, from where it ends now and at the speed the cut before has, as the window
    // moves the pad with Echo's keyboard on the same spring. Stepped with the settle (``ZoomCut``), never left to an
    // animation of UIKit's, which runs apart from it: in the simulator, an iPhone's picture zoomed 1.9 times by hand
    // had up to 45 points of bare card under its foot as the keyboard came, and where the animation still ran as the
    // zoom came to rest, 4 times in 10, it held the scroll view where it had been scrolled for one refresh more, with
    // none of the picture in it.
    private func cut(
      _ shown: (scale: CGFloat, zoom: CGFloat, origin: CGPoint),
      to room: CGRect,
      response: CGFloat,
      after before: ZoomCut?
    ) -> ZoomCut? {
      guard before != nil || scroller.frame != room else {
        return nil
      }
      let foot = min(shown.origin.y + canvas.bounds.height * shown.scale, scroller.frame.maxY)
      return ZoomCut(from: foot, speed: before?.speed ?? .zero, to: room, response: response)
    }

    // The Mac is asked for what shows where a zoom past Fit, the pane's, comes to rest.
    private func ask(for landing: ZoomLanding) {
      guard let pane, let target = pane.zoomed else {
        return
      }
      let (_, layout) = laidOut(at: pane.zoom, target: target)
      pane.shows(landing.part.rect, pixels: layout.viewport, zoom: target)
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
      guard case .settling(var settle) = zooming else {
        return
      }
      let now = settle.step(at: time, after: last)
      let asks = settle.waits.step(at: time, roomComing: pane?.keyboardRoomComing == true)
      zooming = .settling(settle)
      if asks {
        ask(for: settle.landing)
      }
      guard !now.rests else {
        rest(at: settle.landing, by: settle.mover)
        return
      }
      // A taller room scrolls less far, and UIKit brings the picture back as the scroll view is laid out: before the
      // picture is shown, which reads where it is scrolled to.
      if let cut = settle.cut {
        scroller.frame = cut.frame
        scroller.layoutIfNeeded()
      }
      show(scale: now.scale, offset: now.offset, by: settle.mover)
      if let pane, pane.livePinch.zoom != nil, let fit = pane.fit, fit > 0, let shown = shownNow {
        pane.livePinch.zoom = shown.zoom / fit
      }
    }
  }
#endif
