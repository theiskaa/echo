#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  /// Where the picture, the pad and what is drawn round them stand on the stage.
  extension StageView {
    /// Whether a point of the stage is on the picture, rather than in the room around it: on what shows of it, where
    /// its card stands, as a picture shorter than what shows may stand anywhere down it.
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it is.
    func onPicture(_ point: CGPoint) -> Bool {
      let shows = card.frame.isEmpty ? scroller.frame : card.frame
      return shows.contains(point)
    }

    /// Where a part of the display is, in the app window's points.
    func onGlass(_ share: CGRect) -> CGRect? {
      window == nil ? nil : canvas.convert(CaretMove.box(share, on: canvas.bounds.size), to: nil)
    }

    /// Stands the text input the on-screen keyboard types into at the place the person works on the picture, so the
    /// keyboard's own marks, as an input method's candidates, show by the Mac's field; at the picture's foot without
    /// one.
    func placeTyper() {
      guard let holder = typer.superview else {
        return
      }
      let share = pane?.place ?? Self.noPlace
      let size = canvas.bounds.size
      let point = canvas.convert(CGPoint(x: share.x * size.width, y: share.y * size.height), to: holder)
      let caret = MainLayout.typingCaret
      typer.frame = CGRect(origin: CGPoint(x: point.x, y: point.y - caret.height / 2), size: caret)
    }

    /// Stands the ring and the card round what shows of the picture as it rests or scrolls.
    func placeShown() {
      standShown(shownFrame(scale: 1, offset: scroller.contentOffset, in: scroller.frame))
    }

    /// Stands what the stage draws round what shows of the picture there: the control ring and the card, which casts
    /// no shadow on a trackpad standing under it.
    ///
    /// - Parameter frame: What shows of the picture, on the stage.
    func standShown(_ frame: CGRect) {
      ring.place(frame)
      card.isBare = fills && !(zooming.isSmaller && frame != scroller.frame)
      cutToCard()
      ring.isHidden = fills
      card.place(frame, clipped: convert(frame, to: scroller), shadowed: !padStands(under: frame))
    }

    /// Cuts the picture to the card's shape round what shows, at any zoom, so it has the card's corner however it lies
    /// in the stage: the stage does, not the Metal layer. A picture on no card is square, and the scroll view's own
    /// bounds cut it: through the shape as well, each 1,260 × 2,736 picture took the GPU 0.32 ms to show, and 0.27 ms
    /// without (M5 Pro).
    func cutToCard() {
      scroller.mask = card.isBare ? nil : card.clip
    }

    // Whether the trackpad stands in the room under the picture, rather than being the picture: as it begins below the
    // top of what shows of the picture, also while its place is told after the picture grew over the one it had. A
    // picture that is the pad may rise past the stage's top for Echo's keyboard, and its pad then begins at that top.
    private func padStands(under picture: CGRect) -> Bool {
      guard pane?.input.roomIsTrackpad == true, let pad else {
        return false
      }
      return pad.minY > max(picture.minY, .zero)
    }

    /// The screen's pixels per point as the panel draws them.
    var nativeScale: CGFloat {
      window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
    }

    /// Stands the layer over the part of the display the pictures drawn now show, at once, drawing them at their own
    /// pixels, and the stills where theirs show: on whole pixels at rest, and as they are while a zoom moves, so the
    /// zoom's transform scales them with the picture and they come to whole pixels once, as it rests.
    func placeLayer() {
      guard let pane, let layout else {
        return
      }
      let snapped = zooming.isIdle
      let layer = layout.layer(for: pane.region, snapped: snapped)
      CALayer.atOnce {
        pane.metalLayer.frame = layer.frame
        pane.metalLayer.drawableSize = pane.pictures ?? layer.pixels
      }
      pane.stills.place({ layout.layer(for: $0, snapped: snapped).frame }, region: pane.region)
      cornerMoved()
    }

    /// How many of the screen's pixels across a part of the display spans at the zoom shown, or the one a zoom under
    /// way comes to rest at.
    ///
    /// - Parameter region: The part; nil for all of the display.
    /// - Returns: The pixels.
    func spans(_ region: Region?) -> CGFloat {
      guard let pane, let points = pane.points, let zoom = pane.zoomed ?? pane.fit else {
        return .zero
      }
      let share = region.map { CGFloat(Pointer.share($0.width)) } ?? 1
      return share * points.width * zoom * nativeScale
    }

    /// What of the display shows with the picture scrolled to `offset`, as shares of it; nil at Fit.
    ///
    /// - Parameters:
    ///   - layout: The picture as laid out.
    ///   - offset: Where it scrolled to; where it is unless said.
    /// - Returns: The part.
    func shownPart(_ layout: StageLayout, at offset: CGPoint? = nil) -> CGRect? {
      guard !layout.fits else {
        return nil
      }
      return shownPart(of: layout.size, at: offset ?? scroller.contentOffset).rect
    }

    /// What of the display shows with a picture as large as `picture` where the scroll view is, or seems, scrolled to
    /// `offset`.
    ///
    /// - Parameters:
    ///   - picture: The picture's size as it shows, in points.
    ///   - offset: Where it is scrolled to, in points.
    /// - Returns: The part.
    func shownPart(of picture: CGSize, at offset: CGPoint) -> ShownPart {
      ShownPart(offset: CGPoint(x: offset.x, y: offset.y + coverTop), room: uncovered.size, picture: picture)
    }

    /// Where the zoomed view scrolls to for `middle` to be in the middle of what shows, or as near it as the picture's
    /// edges let it.
    ///
    /// - Parameters:
    ///   - middle: The place, as shares of the display.
    ///   - layout: The picture as laid out.
    /// - Returns: The offset, in points.
    func offset(about middle: CGPoint, in layout: StageLayout) -> CGPoint {
      let room = uncovered.size
      return layout.offset(ShownPart.offset(middle: middle, room: room, picture: layout.size), room: room)
    }

    /// The point of the picture that shows at a point of its view, through the transform a zoom under way or settling
    /// shows the picture by, so one over what the zoom brought into sight is on it.
    ///
    /// - Parameter point: The point, in the picture's view.
    /// - Returns: The point, in the picture's own points.
    func picturePoint(under point: CGPoint) -> CGPoint {
      PinchTransform.point(
        under: point,
        of: CATransform3DGetAffineTransform(canvas.layer.sublayerTransform),
        size: canvas.bounds.size
      )
    }

    /// The part of the picture shown, on the stage: none of it under the keys row.
    var shownRect: CGRect {
      convert(canvas.bounds, from: canvas)
        .intersection(uncovered)
    }

    /// Where the picture's view stands on the stage, less what a keyboard covers at its foot and the bar at its top.
    var uncovered: CGRect {
      let picture = scroller.frame
      let height = max(.zero, picture.height - cover - coverTop)
      return CGRect(x: picture.minX, y: picture.minY + coverTop, width: picture.width, height: height)
    }

    // The pad as the room under the picture draws it, on the stage: under the picture at Fit, and where a zoom past
    // Fit keeps it; beside the rail, and in Trackpad mode held sideways with no deck (``PicturePad``), what shows of
    // the picture itself; nil where none shows.
    var pad: CGRect? {
      guard let picture = pictureFrame else {
        return nil
      }
      if besideRail {
        return scroller.frame.intersection(bounds)
      }
      if let pane, let zoomed = pane.zoomed, let split = pane.padSplit(at: zoomed) {
        return split.pad
      }
      let deck = DeckRule.frame(
        in: bounds.size,
        picture: picture,
        cover: pane?.room?.cover,
        halves: pane?.room?.halves
      )
      guard pane?.input.roomIsTrackpad == true, PicturePad.holds(room: bounds.size, deck: deck) else {
        return deck
      }
      return scroller.frame.intersection(bounds)
    }

    // The places on the pad as the person has them, on the stage, over a strip of typed text at its foot.
    func padPlaces(_ pad: CGRect) -> PadPlaces {
      PadPlaces(pad: pane?.room?.overStrip(pad) ?? pad, leftHanded: pane?.events.padPlaces().leftHanded == true)
    }

    // Whether the picture stands beside the rail, where it is Trackpad mode's pad and the page's bar is hidden.
    var besideRail: Bool {
      pane?.room?.rail != nil
    }

    /// Whether the picture fills the room, as in full screen, where little of Echo's stands on it.
    var fills: Bool {
      pane?.room?.fills == true
    }

    // The shown display's size in the Mac's points, which two fingers' scroll is scaled to: the picture's own size
    // until the Mac says.
    var display: CGSize {
      pane?.points ?? canvas.bounds.size
    }

    // Where the keyboard's marks stand before the person worked anywhere on the picture, as a share of it: the middle
    // of its foot.
    private static let noPlace = CGPoint(x: 0.5, y: 1)
  }
#endif
