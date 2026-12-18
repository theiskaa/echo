import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import QuartzCore

/// The generations of the Mac's picture: where each one's layer stands, the still that stands for the one before
/// until its pictures take its place, and the picture and its stills hidden while the scene is away.
extension StagePane {
  /// A new generation of the Mac's picture started: the layer stands over the part it shows before its pictures draw,
  /// at their own pixels, so each of the Mac's pixels lands where the pictures before showed it. Until its pictures
  /// take its place, a still of the last picture shown before stands where that showed, over the last picture of the
  /// whole display, and the layer waits behind them, so it never shows the picture before at the new place: a picture
  /// as fine as what stands, judged at the zoom the view rests at, or one that changes what shows, takes its place, for
  /// at most ``Motion/sharpenWait`` after the first (``StillSwap``); what stood for a picture that never showed stays.
  /// Each frame
  /// counts once, as it reaches the layer, however often it is drawn again. The home's still is made of this
  /// generation's pictures from now on, where it is of the display shown. A generation of a display other than the one
  /// shown isn't placed, and what lands at a place waits from then, nor one whose display or visit changed while the
  /// still was made; the first picture of one placed shows what lands at a place goes to again. What the wait for
  /// its pictures tells acts only while it is still the latest generation placed.
  ///
  /// - Parameter started: The generation.
  /// - Returns: Whether it was placed, so its pictures may go.
  @discardableResult
  func started(_ started: StreamStarted) async -> Bool {
    // The Mac shows another display: what lands at a place waits until it shows this one, and a picture of this one on
    // its way reveals nothing meanwhile. A wait for its start goes on as it was, as the Mac offers the display before
    // again with whatever it tells, or begins.
    if let display, started.display != display {
      input.fence.awaitDisplay()
      let waits = startAwaited == placings
      placings &+= 1
      if waits {
        startAwaited = placings
      } else {
        swapTimer?.cancel()
        awaitStart()
      }
      return false
    }
    moving.started()
    if started.display == display {
      still.shows(started.generation)
    }
    let visit = visits
    let placing = placings
    let fetched = await drawn.still()
    // The visit ended, or another began, or another display was switched to, while the still was fetched: its
    // generation stands on nothing.
    guard visit == visits, placing == placings else {
      return false
    }
    // Only a still whose generation's part is known stands, where that generation of its own session showed it, and
    // only over its own display: a picture of the display before, drawn late, never covers the new one.
    let part = fetched.flatMap { still in
      parts.part(of: still.generation, session: still.session, display: started.display)
    }
    let still = part == nil ? nil : fetched
    stills.stand(still?.image, region: part?.region, qp: still?.qp ?? .zero, over: metalLayer)
    stage.placed()
    parts.started(started, session: drawn.session)
    region = started.region
    let size = CGSize(width: Int(started.width), height: Int(started.height))
    pictures = size
    // The layer's drawables are of the generation's size before any of its pictures may go, with a stage or without.
    CALayer.atOnce {
      metalLayer.drawableSize = size
    }
    let generation = started.generation
    let standing = stills.cover.standing(over: started.region, pixels: { CGFloat($0.width) }, spans: stage.spans)
    let detail = CGFloat(started.width) / max(1, stage.spans(started.region))
    placings &+= 1
    awaitPictures(of: generation, bar: StillSwap.bar(over: standing, detail: detail))
    stage.placed()
    return true
  }

  /// Waits for pictures of `generation` to take the place of what stands for the picture before: the layer comes back,
  /// fading in or at once, as one may, at most ``Motion/sharpenWait`` after the first, and what lands at a place goes
  /// to the Mac again only then, as the person sees where it lands; the Mac is asked for the picture again while the
  /// first doesn't come. It acts only until another generation is placed, or the display or the visit changes.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - bar: The coarsest encoding that may take the still's place (``StillSwap/bar(over:detail:)``); nil for any.
  ///   - stale: A frame of it drawn before, which doesn't count when drawn again, nor does any before it; nil for
  ///     none.
  func awaitPictures(of generation: UInt32, bar: UInt8? = nil, after stale: UInt32? = nil) {
    let placed = placings
    swapTimer?.cancel()
    drawn.await(generation, bar: bar, stale: stale) { [weak self] in
      guard let self, placings == placed else {
        return
      }
      askTime.answered(at: elapsed())
      waitForSharpening(generation, placed: placed)
    } drawn: { [weak self] fades in
      guard let self, placings == placed else {
        return
      }
      askTime.answered(at: elapsed())
      swapTimer?.cancel()
      stills.firstDrawn(in: metalLayer, fades: fades)
      input.fence.displayShown()
    }
    awaitFirstPicture(generation, placed: placed, tries: Self.firstPictureTries)
  }

  // How many times the Mac is asked for a part's picture again while its first picture, or its start, doesn't come.
  static let firstPictureTries = 3

  // A generation placed waits at most ``Motion/firstPictureWait`` for its first picture: with none drawn by then the
  // Mac is asked for the picture again, which it starts with a key frame, and the wait starts over, a few times at
  // most, after which the visit says no picture drew. The wait goes as the first picture is drawn, as another
  // generation is placed, or as the display or the visit changes.
  private func awaitFirstPicture(_ generation: UInt32, placed: Int, tries: Int) {
    swapTimer = after(Motion.firstPictureWait) { pane in
      guard pane.placings == placed, pane.drawn.awaitsFirst(of: generation) else {
        return
      }
      pane.waitedForPicture(tries: tries) {
        pane.awaitFirstPicture(generation, placed: placed, tries: $0)
      }
    }
  }

  /// A display switched to waits at most ``Motion/firstPictureWait`` for the Mac to start its picture: with none placed
  /// by then the Mac is asked for the picture again, a few times at most, after which the visit says no picture drew.
  /// The wait goes as a generation is placed, or as the display or the visit changes.
  ///
  /// - Parameter tries: How many times the Mac is asked again at most.
  func awaitStart(tries: Int = StagePane.firstPictureTries) {
    startAwaited = placings
    swapTimer = after(Motion.firstPictureWait) { pane in
      guard pane.placings == pane.startAwaited else {
        return
      }
      pane.waitedForPicture(tries: tries) {
        pane.awaitStart(tries: $0)
      }
    }
  }

  /// The person asked for the picture again, after the visit said none drew: the Mac is asked, and the wait for it
  /// starts over with every try, for the first picture of the generation placed, or for a start where none is. The
  /// Mac may go on with the same generation, which places nothing new to wait for.
  func askAgain() {
    askForPicture()
    waitAfresh(forStart: true)
  }

  /// A wait for a picture under way starts over with every try: for the first picture of the generation awaited, or,
  /// with none placed, for a start, there only where `forStart` or a display switched to waits for one.
  ///
  /// - Parameter forStart: Whether a start is waited for even where no display switched to waits for one.
  func waitAfresh(forStart: Bool) {
    if parts.isEmpty {
      if forStart || input.fence.awaits {
        swapTimer?.cancel()
        awaitStart()
      }
    } else if let generation = drawn.now().awaited, drawn.awaitsFirst(of: generation) {
      swapTimer?.cancel()
      awaitFirstPicture(generation, placed: placings, tries: Self.firstPictureTries)
    }
  }

  // A wait for a picture ended with none: while what is told is held, an ask would only wait for the hold, so the
  // wait starts over with no try spent; else the Mac is asked again and the wait starts over with one fewer, and with
  // none left the visit says no picture drew.
  private func waitedForPicture(tries: Int, again: (Int) -> Void) {
    if report.isHeld {
      again(tries)
    } else if tries > 0 {
      Log.stage.notice("No picture drew in time: asked for the picture again")
      askForPicture()
      again(tries - 1)
    } else {
      Log.stage.notice("No picture drew after asking again: the visit says so")
      events.noPicture()
    }
  }

  // The first picture of a generation that waits for the pictures that sharpen it was drawn: it waits at most
  // ``Motion/sharpenWait`` more.
  private func waitForSharpening(_ generation: UInt32, placed: Int) {
    swapTimer?.cancel()
    swapTimer = after(Motion.sharpenWait) { pane in
      guard pane.placings == placed else {
        return
      }
      pane.drawn.enough(generation)?()
    }
  }

  /// Hides the picture, or shows it again, with the stills that stand for pictures no longer drawn, which a zoomed
  /// picture has under it, and the home's still of it, whose layer is emptied. Hidden as the scene goes to the
  /// background, before the handler that said so returns, so the snapshot the system takes and keeps of the app never
  /// holds the Mac's screen, large or small. While the scene is only inactive, under Control Center, a notification
  /// or the app switcher, all stay as they were.
  ///
  /// - Parameter hidden: Whether the picture hides.
  func hide(_ hidden: Bool) {
    CALayer.atOnce {
      metalLayer.isHidden = hidden
      stills.hide(hidden)
      still.hide(hidden)
    }
    if hidden {
      CATransaction.flush()
    }
  }
}
