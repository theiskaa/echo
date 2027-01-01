import AppKit
import EchoFront
import EchoUI
import EchoWire

/// What the pane tells the other Mac of the picture: its viewport, once per change, all of the display at Fit or the
/// part a zoom shows, and the picture asked for again. No ordinary report goes while a resize or a zoom moves it; a
/// zoom asks for itself, a pinch for the zoom it reaches before the fingers lift and a settle for where it comes to
/// rest as it sets off.
extension PicturePane {
  /// Asks the other Mac for the picture again at the size it shows now, which starts it afresh there; during a resize,
  /// once it ends, at the size it went to.
  func askForPicture() {
    report.ask()
    reportViewport()
  }

  /// The person asked for the picture again, after the visit said none drew: the other Mac is asked, and the wait for
  /// it starts over with every try.
  func askAgain() {
    placing.askAgain()
  }

  /// Whether the window can be seen: minimised or wholly covered, nothing is drawn, so a wait for a picture spends no
  /// try and asks nothing, and starts over once it can be seen again and the picture kept has been drawn.
  ///
  /// - Parameter visible: Whether it can be seen.
  func see(_ visible: Bool) {
    placing.see(visible)
  }

  /// Holds the viewport while the picture's room is on its way to another size, as the window enters or leaves full
  /// screen, so the other Mac is told only the size it goes to.
  ///
  /// - Parameter reason: Why it waits, let go on its own.
  func holdReports(_ reason: ViewportHold) {
    report.hold(reason)
  }

  /// Lets the viewport go for `reason`, telling the size the picture went to if it changed and nothing else holds it.
  ///
  /// - Parameter reason: Why it waited.
  func releaseReports(_ reason: ViewportHold) {
    report.release(reason)
    reportViewport()
  }

  /// Tells the other Mac the viewport the picture has at Fit in `room`, which the window is on its way to, so its
  /// picture starts once, at its final size.
  ///
  /// - Parameter room: The picture's room once the window gets there, in points.
  func tellAhead(room: CGSize) {
    // Zoomed, the viewport follows the zoom whatever the room.
    guard let display, laysOutFit else {
      return
    }
    let pixels = fitPixels(in: room)
    let viewport = Viewport(display: display.id, width: UInt32(pixels.width), height: UInt32(pixels.height))
    if let told = report.ahead(viewport) {
      events.resized(told)
    }
  }

  /// Tells the other Mac the picture's viewport, if it is to be told now: at Fit all of the display at the picture's
  /// pixels; zoomed and at rest, the part that shows with a margin, or all of it, as ``RegionAsk`` says, at this Mac's
  /// pixels but never more than the display's own; nothing while a pinch or a settle moves it, but what a settle held
  /// for its picture asked, again.
  func reportViewport() {
    if zoomHoldsViewport {
      guard zooms.settleHold != nil else {
        return
      }
    } else if laysOutFit {
      zooms.ask(shown: nil, zoom: .zero, picture: picture.pixels)
    } else if let value = zooms.laidOut {
      zooms.ask(shown: shownPart?.rect, zoom: value, picture: wholePixels)
    }
    tellAsked()
  }

  /// Whether a pinch or a settle moves the zoom, so the viewport waits to be told until it rests.
  var zoomHoldsViewport: Bool {
    !zooms.phase.isIdle && (!laysOutFit || zooms.shown != nil)
  }

  /// The pixels all of the display takes at Fit.
  ///
  /// - Parameter room: The room it is at Fit in, in points.
  /// - Returns: The pixels.
  func fitPixels(in room: CGSize) -> CGSize {
    picture.scale.pixels(PictureFit.frame(display: picture.shape, in: room).size)
  }

  /// Tells the other Mac what is asked of the display shown now, if it is to be told now: all of it once, before the
  /// first part of it (``WholeFirst``).
  ///
  /// - Returns: Whether it was told now.
  @discardableResult
  func tellAsked() -> Bool {
    guard let display else {
      return false
    }
    let pixels = zooms.ask.pixels
    let viewport = Viewport(
      display: display.id,
      width: UInt32(pixels.width),
      height: UInt32(pixels.height),
      region: zooms.ask.region
    )
    return tell(wholeFirst.viewport(viewport, fit: fitPixels(in: zoomRoom)))
  }

  /// A new generation's first picture drew, which answers what was last asked of the other Mac (``AskTime``): the part
  /// that shows is asked for, where that was all of the display first (``WholeFirst``).
  func answered() {
    zooms.askTime.answered(at: elapsed())
    wholeFirst.drew(picture.placed?.region)
    tellAsked()
  }

  /// A message took the picture's place, as while the other Mac is locked, or the picture came back: the stills are let
  /// go, and back, what the other Mac is asked for is told afresh (``WholeFirst``).
  func pictureGaveWay() {
    placing.stills.drop()
    if !wholeFirst.isHidden {
      tellAsked()
    }
  }

  /// How many of this Mac's pixels across a part of the display spans at the zoom the view rests at, or a settle under
  /// way comes to rest at, so a new generation's pictures are judged where they will show (``StillSwap``).
  ///
  /// - Parameter region: The part; nil for all of the display.
  /// - Returns: The pixels.
  func restingSpans(_ region: Region?) -> CGFloat {
    guard let fit = fitValue else {
      return .zero
    }
    // A pinch under way shows the picture at its own zoom, as a transform of it as laid out.
    var zoom = zooms.shown?.value ?? zooms.laidOut ?? fit
    if case .settling = zooms.phase {
      zoom = zooms.settlesTo.value(fit: fit)
    }
    return PictureParts.share(region).width * picture.shape.width * zoom
  }

  /// Tells the other Mac `viewport`, if it is to be told now.
  ///
  /// - Parameter viewport: The viewport.
  /// - Returns: Whether it was told now: not while held, nor when it is the one told last.
  @discardableResult
  func tell(_ viewport: Viewport) -> Bool {
    guard let told = report.next(viewport) else {
      return false
    }
    zooms.askTime.asked(at: elapsed())
    events.resized(told)
    return true
  }
}
