import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// Zooms in or out a step of about a quarter, stopping on Fit and 100%, about the middle of what shows, on the settle
  /// spring, as the View menu or its keys ask. A pinch under way keeps the zoom.
  ///
  /// - Parameter zoomingIn: Whether in.
  func step(in zoomingIn: Bool) {
    guard let fit = fitValue, let value = aimedValue else {
      return
    }
    let target = PictureZoom.quarterStep(from: value, fit: fit, in: zoomingIn)
    zoom(to: target, about: nil)
  }

  /// Zooms to `target` on the settle spring, about `point` of what shows, its middle for none. A settle under way
  /// goes on there from where it shows at the speed it has; a pinch under way keeps the zoom.
  ///
  /// - Parameters:
  ///   - target: The zoom.
  ///   - point: What stays where it is, from the top left of what shows; nil for its middle.
  func zoom(to target: PictureZoom, about point: CGPoint?) {
    if case .following = zooms.phase {
      return
    }
    guard let fit = fitValue, aimedValue != target.value(fit: fit) || zooms.zoom != target else {
      return
    }
    let room = zoomRoom
    let now = CACurrentMediaTime()
    let speed = zooms.phase.speed(at: now)
    let drift = zooms.phase.drift(at: now)
    let pinch = pinch(about: point ?? CGPoint(x: room.width / 2, y: room.height / 2))
    caretScroll.stop()
    typing.handMoved()
    settle(pinch, to: target, speed: speed, drift: drift, by: .hand)
  }

  /// Fit or 100% chosen by the person, or a zoom to type, on the settle spring from where the picture shows at the
  /// speed it has: 100% from Fit opens at the picture's top left, where the other Mac's menu bar is, a zoom to type
  /// about its place, and 100% from another zoom about the middle of what shows. Already resting there, nothing moves.
  ///
  /// - Parameters:
  ///   - target: Fit, 100%, or the zoom a zoom to type chose.
  ///   - place: The place a zoom to type stands about, as shares of the display; nil for none.
  ///   - mover: What zooms it.
  func spring(to target: PictureZoom, about place: CGPoint?, by mover: ZoomHint.Mover) {
    guard let fit = fitValue, let scroll = scroll(at: target.value(fit: fit)) else {
      return
    }
    let there = target == .fit ? laysOutFit : zooms.laidOut == target.value(fit: fit)
    if zooms.phase.isIdle, zooms.zoom == target, there {
      return
    }
    let room = zoomRoom
    let middle: CGPoint? =
      if target == .fit {
        nil
      } else if let place {
        place
      } else if aimedZoom == .fit {
        CGPoint(x: room.width / 2 / scroll.size.width, y: room.height / 2 / scroll.size.height)
      } else {
        shownPart?.middle ?? PaneZooming.centre
      }
    let now = CACurrentMediaTime()
    let speed = zooms.phase.speed(at: now)
    let drift = zooms.phase.drift(at: now)
    let pinch = pinch(about: CGPoint(x: room.width / 2, y: room.height / 2))
    settle(pinch, to: target, middle: middle, speed: speed, drift: drift, by: mover, chosen: true)
  }

  // A zoom from what shows now, holding the point of the picture under `point` of what shows.
  func pinch(about point: CGPoint) -> PicturePinch {
    let value = shownValue ?? 1
    let offset = scrolledTo
    let size = shownSize
    let anchor = CGPoint(
      x: size.width > 0 ? (point.x + offset.x) / size.width : PaneZooming.centre.x,
      y: size.height > 0 ? (point.y + offset.y) / size.height : PaneZooming.centre.y
    )
    return PicturePinch(anchor: anchor, from: value, laidOut: value, shown: value, at: point)
  }

  /// Where an event is, from the top left of what shows.
  ///
  /// - Parameter event: The event.
  /// - Returns: Its point.
  func roomPoint(of event: NSEvent) -> CGPoint {
    let clip = scroller.contentView
    let point = clip.convert(event.locationInWindow, from: nil)
    return CGPoint(x: point.x - clip.bounds.minX, y: clip.bounds.maxY - point.y)
  }

  /// A step of a pinch on the trackpad: it zooms about the pointer, which stays still, the picture following the
  /// fingers counted from their landing and giving a little past either end; let go, it is carried on by its speed
  /// onto where it comes to rest (``PictureZoom/landing(_:speed:fit:)``) and settles there.
  ///
  /// - Parameter event: The pinch's step.
  func pinched(_ event: NSEvent) {
    switch event.phase {
    case .began:
      beginPinch(at: roomPoint(of: event), time: event.timestamp)
    case .changed:
      if zooms.pinch == nil {
        beginPinch(at: roomPoint(of: event), time: event.timestamp)
      }
      movePinch(event.magnification, time: event.timestamp)
    case .ended, .cancelled:
      endPinch(time: event.timestamp)
    default:
      break
    }
  }

  /// A step of a scroll that zooms the picture, as one with ⌘ while watching does (``ScrollRoute``): a trackpad's,
  /// from its start to its end, zooms about the pointer as a pinch does, ``PictureZoom/scrollStep`` points zooming by a
  /// quarter, up zooming in, and settles where it ends, with no flick; each step of a mouse's wheel zooms there on the
  /// settle spring, from where a zoom under way goes, ``PictureZoom/lineStep`` points a line where it has no fine
  /// steps. Either rests on Fit or 100% near one and never passes Fit or the most. The coast after a trackpad's lift
  /// zooms nothing.
  ///
  /// - Parameter event: The scroll's step.
  func scrollZoomed(_ event: NSEvent) {
    guard event.momentumPhase.isEmpty else {
      return
    }
    let factor = PictureZoom.scrolled(event.scrollingDeltaY, lines: !event.hasPreciseScrollingDeltas)
    switch event.phase {
    case .began:
      beginPinch(at: roomPoint(of: event), time: event.timestamp)
      movePinch(factor - 1, time: event.timestamp)
    case .changed:
      if zooms.pinch == nil {
        beginPinch(at: roomPoint(of: event), time: event.timestamp)
      }
      movePinch(factor - 1, time: event.timestamp)
    case .ended, .cancelled:
      letGo(speed: .zero)
    case []:
      guard event.scrollingDeltaY != 0, let fit = fitValue, let value = aimedValue else {
        return
      }
      let target = PictureZoom.landing(value * factor, fit: fit)
      zoom(to: target, about: roomPoint(of: event))
    default:
      break
    }
  }

  /// The fingers land, the pointer at `point`, from the top left of what shows, at `time`, in seconds.
  ///
  /// - Parameters:
  ///   - point: Where the pointer is.
  ///   - time: When.
  func beginPinch(at point: CGPoint, time: TimeInterval) {
    settleLink?.invalidate()
    settleLink = nil
    zooms.dropHold()
    caretScroll.stop()
    typing.handMoved()
    zooms.phase = .following(pinch(about: point))
    zooms.pinch = PinchReading(at: time)
    zooms.pinchBegins()
  }

  /// A step of the pinch, growing it by `magnification`, at `time`, in seconds.
  ///
  /// - Parameters:
  ///   - magnification: The share the step grows the spread by.
  ///   - time: When.
  func movePinch(_ magnification: CGFloat, time: TimeInterval) {
    guard let fit = fitValue, case .following(var pinch) = zooms.phase, var reading = zooms.pinch else {
      return
    }
    reading.step(magnification, at: time)
    zooms.pinch = reading
    pinch.shown = PictureZoom.shown(pinch.asked(at: reading.spread), fit: fit, gives: !reduceMotion())
    zooms.phase = .following(pinch)
    show(pinch)
    zoomMoved(by: .hand)
    pinchMoved()
  }

  /// The fingers lift at `time`, in seconds: the zoom is carried on by its speed to where it rests, which on a Mac may
  /// be between Fit and 100% however near the two are, and settles there.
  ///
  /// - Parameter time: When.
  func endPinch(time: TimeInterval) {
    letGo(speed: reduceMotion() ? .zero : zooms.pinch?.speed(liftedAt: time) ?? .zero)
  }

  // A zoom by hand let go at `speed`, in log zoom a second, is carried on by it to where it rests, and settles there.
  private func letGo(speed: CGFloat) {
    zooms.pinchPauseEnds()
    guard let fit = fitValue, case .following(let pinch) = zooms.phase, zooms.pinch != nil else {
      return
    }
    zooms.pinch = nil
    // Past an end the picture showed moving slower than the fingers, by its give.
    let shows = PictureZoom.shownSpeed(speed, shown: pinch.shown, fit: fit)
    let landing = PictureZoom.landing(pinch.shown, speed: shows, fit: fit)
    settle(self.pinch(about: pinch.at), to: landing, speed: shows, by: .hand)
  }

  /// The picture shown at the pinch's zoom, its anchor where it stands.
  ///
  /// - Parameter pinch: The pinch.
  func show(_ pinch: PicturePinch) {
    guard let scroll = scroll(at: pinch.shown, whole: false) else {
      return
    }
    let offset = CGPoint(
      x: pinch.anchor.x * scroll.size.width - pinch.at.x,
      y: pinch.anchor.y * scroll.size.height - pinch.at.y
    )
    show(at: pinch.shown, offset: offset)
  }
}
