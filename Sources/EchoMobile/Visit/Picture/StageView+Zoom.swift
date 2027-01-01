#if os(iOS)
  import EchoFront
  import EchoUI
  import SwiftUI
  import UIKit
  import os

  /// What every zoom shares: how it begins and ends, how the picture shows while it moves, and where it stands at each.
  extension StageView {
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
    ///   - asked: The scale of the picture's view as laid out.
    ///   - wanted: Where the scroll view seems scrolled to, in the scaled picture's points.
    ///   - mover: What zooms it.
    func show(scale asked: CGFloat, offset wanted: CGPoint, by mover: ZoomHint.Mover) {
      let (scale, offset) = covering(asked, wanted)
      let transform = PinchTransform.transform(
        scale: scale,
        offset: offset,
        scrolled: scroller.bounds.origin,
        size: canvas.bounds.size
      )
      canvas.layer.sublayerTransform = CATransform3DMakeAffineTransform(transform)
      marks.keepSize(under: scale)
      let frame = shownFrame(scale: scale, offset: offset, in: scroller.frame)
      standShown(frame)
      pane?.livePinch.corner = CGPoint(x: frame.maxX, y: frame.maxY)
      hintFollows(scale: scale, offset: offset, by: mover)
    }

    // Where the picture fills the room, the nearest scale and offset that leave nothing of it bare, whatever a spring
    // or the fingers carry it past, but for a pinch on its way out, whose picture stands in the middle of what it
    // leaves bare; as they are anywhere else.
    private func covering(_ scale: CGFloat, _ offset: CGPoint) -> (scale: CGFloat, offset: CGPoint) {
      let (size, room) = (canvas.bounds.size, scroller.frame.size)
      guard fills, size.width > .zero, size.height > .zero else {
        return (scale, offset)
      }
      let scale = zooming.isSmaller ? scale : max(scale, room.width / size.width, room.height / size.height)
      return (
        scale,
        CGPoint(
          x: Self.covering(offset.x, past: size.width * scale - room.width),
          y: Self.covering(offset.y, past: size.height * scale - max(.zero, room.height - cover))
        )
      )
    }

    // Along one side: inside how far the picture reaches `past` the room, or in the room's middle where it is shorter.
    private static func covering(_ offset: CGFloat, past: CGFloat) -> CGFloat {
      past < .zero ? past / 2 : min(max(offset, .zero), past)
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

    /// How the picture shows now, through the transform a zoom under way shows it by: the scale of its view as laid
    /// out, the zoom that is, in screen points for each of the Mac's points, and where its top left stands on the
    /// stage. Nil until the picture is laid out at a known display.
    var shownNow: (scale: CGFloat, zoom: CGFloat, origin: CGPoint)? {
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

    /// A zoom from what shows now, holding the point of the picture under `point` of the stage, or under Trackpad
    /// mode's pointer where that shows.
    func pinch(about point: CGPoint) -> PicturePinch? {
      guard let pane, let fit = pane.fit, let shown = shownNow else {
        return nil
      }
      let size = canvas.bounds.size
      let anchor = trackpadPointer ?? point
      // At rest it begins at the pane's zoom, which the layout's whole pixels may round a little from.
      let zoom = zooming.isIdle ? pane.zoomed ?? fit : shown.zoom
      return PicturePinch(
        anchor: CGPoint(
          x: (anchor.x - shown.origin.x) / (size.width * shown.scale),
          y: (anchor.y - shown.origin.y) / (size.height * shown.scale)
        ),
        from: fills ? PinchOut.asked(shown: zoom, fit: fit) : zoom,
        laidOut: shown.zoom / shown.scale,
        shown: zoom,
        at: anchor,
        lead: pane.lead,
        atTop: pane.zoomsFromTop
      )
    }

    /// A zoom begins, to follow fingers or a trackpad about `point`: from rest, or from where a settle that no finger
    /// catches (``catchZoom()``) shows the picture. The view kept on the caret stops, the picture's own pan ends, and
    /// the refreshes that step it start.
    @discardableResult
    func beginZoom(about point: CGPoint) -> PicturePinch? {
      if case .following = zooming {
        return nil
      }
      guard let pinch = pinch(about: point) else {
        return nil
      }
      // The view kept on the caret stops: a trackpad's pinch or a scroll with ⌘ lands no finger that would stop it.
      stopFollowing()
      // The pinch moves the picture now.
      cancelPicturePan()
      zooming = .following(StageFollow(pinch: pinch))
      placeLayer()
      pane?.pinchBegins()
      zoomMark = Log.signposter.beginInterval("Zoom")
      zoomFrames.start(in: window?.windowScene)
      return pinch
    }

    /// A zoom went past Fit: the scroll view, which cuts the picture to what shows, stands in all its room at once, as
    /// at any zoom past Fit, so the growing picture isn't cut to its frame at Fit; the window lays nothing out for it,
    /// and follows as the zoom settles.
    func takeRoom(for shown: CGFloat) {
      guard let room = pane?.stands(at: .zoomed(shown))?.frame, scroller.frame != room else {
        return
      }
      scroller.frame = room
      scroller.layoutIfNeeded()
    }

    /// Where the scroll view stands on the stage at `zoom`, how much of it shows uncovered, and the picture as laid out
    /// there at `target`, its size, in the room as it is now.
    func laidOut(at zoom: PictureZoom, target: CGFloat) -> ((frame: CGRect, shown: CGSize), StageLayout) {
      let stands = pane?.stands(at: zoom) ?? (scroller.frame, uncovered.size)
      let layout = StageLayout(
        room: stands.frame.size,
        shown: stands.shown,
        zoom: zoom == .fit ? nil : target,
        display: pane?.shape,
        points: pane?.points,
        nativeScale: nativeScale,
        lead: pane?.lead ?? PictureRoom.centred,
        atTop: pane?.zoomsFromTop == true
      )
      return (stands, layout)
    }

    /// Where a zoom comes to rest at `zoom` in the room as it is now, with the picture as laid out there.
    ///
    /// - Parameters:
    ///   - pinch: The zoom.
    ///   - zoom: The zoom it rests at.
    ///   - target: That zoom, in screen points for each of the Mac's points.
    ///   - middle: The middle of what shows there, as shares of the display; nil to rest about the zoom's anchor.
    /// - Returns: The landing and the layout.
    func landing(
      of pinch: PicturePinch,
      at zoom: PictureZoom,
      target: CGFloat,
      middle: CGPoint? = nil
    ) -> (ZoomLanding, StageLayout) {
      let (stands, layout) = laidOut(at: zoom, target: target)
      let landing = ZoomLanding(
        pinch,
        at: target,
        stands: stands,
        scroll: layout.scroll,
        picture: canvas.bounds.size,
        coverTop: coverTop,
        middle: middle
      )
      return (landing, layout)
    }

    /// The picture's size at Fit, in the room it has at Fit, which may differ from the room it has zoomed.
    var fitSize: CGSize {
      laidOut(at: .fit, target: 1).1.size
    }

    /// Trackpad mode's pointer, while the person controls a zoomed picture, comes back into what shows once the view
    /// moved without it, or as control begins on a view moved while watching (``PointerPush/kept(_:in:)``), and the
    /// Mac's pointer with it.
    func keepPointerInSight() {
      guard let input = pane?.input, let (_, kept) = pointerOutOfSight else {
        return
      }
      let point = convert(kept, to: canvas)
      input.pointerGlided(to: point, in: canvas.bounds.size)
      if marks.showsPointer {
        marks.showPointer(at: point)
      }
    }

    /// A picture laid out anew, as after a turn or as a keyboard comes up, scrolls the least that brings Trackpad
    /// mode's pointer into what shows: nobody moved it, so the Mac's own stays where it is.
    ///
    /// - Parameter layout: The picture as laid out.
    func scrollToPointer(in layout: StageLayout) {
      guard let (pointer, kept) = pointerOutOfSight else {
        return
      }
      let offset = scroller.contentOffset
      let wanted = CGPoint(x: offset.x + pointer.x - kept.x, y: offset.y + pointer.y - kept.y)
      scroller.contentOffset = layout.offset(wanted, room: uncovered.size)
    }

    // Where Trackpad mode's pointer is on the stage while the person controls a zoomed picture that doesn't show it,
    // and the nearest place inside what shows; nil otherwise.
    private var pointerOutOfSight: (at: CGPoint, kept: CGPoint)? {
      guard let input = pane?.input, input.controlling, input.touchMode == .trackpad, let layout, !layout.fits else {
        return nil
      }
      let pointer = convert(input.pointerPoint(in: canvas.bounds.size), from: canvas)
      return PointerPush.kept(pointer, in: uncovered)
        .map { (pointer, $0) }
    }

    /// The zoom under way ends where the picture shows now: what it waited for, its refreshes and the trackpad's
    /// following of a pinch end with it, and the window is told the picture no longer moves.
    func endZoom() {
      pane?.pinchEnds()
      zooming = .idle
      zoomFrames.stop()
      pane?.livePinch.zoom = nil
      pane?.livePinch.corner = nil
      zoomMoves(false)
    }

    /// The window is told whether a zoom past Fit moves the picture, so what it stands in the room under the picture at
    /// Fit fades as the picture grows over it, and back as it rests at Fit again.
    func zoomMoves(_ moves: Bool) {
      guard let pane, pane.zoomMoves != moves else {
        return
      }
      withAnimation(Motion.strong(Motion.crossFade)) {
        pane.zoom(moves: moves)
      }
    }

    /// The trace's mark of the zoom's moves ends, at its let go or as it stops.
    func endZoomMark() {
      if let zoomMark {
        Log.signposter.endInterval("Zoom", zoomMark)
        self.zoomMark = nil
      }
    }

    /// Where Trackpad mode's drawn pointer is on the stage while it shows and the person controls the Mac, which a
    /// pinch of fingers zooms about; nil otherwise.
    var trackpadPointer: CGPoint? {
      guard let input = pane?.input, input.controlling, input.touchMode == .trackpad, marks.showsPointer else {
        return nil
      }
      return convert(input.pointerPoint(in: canvas.bounds.size), from: canvas)
    }
  }
#endif
