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
  /// at most ``Motion/sharpenWait`` after the first (``StillSwap``). A picture that never showed leaves what stood for
  /// it standing, and one of all of the display goes under that where nothing of this session lies there
  /// (``StillCover/takesHidden(_:)``).
  ///
  /// Each frame counts once, as it reaches the layer, however often it is drawn again. The home's still is made of this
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
      input.awaitDisplay()
      waits.startedElsewhere()
      return false
    }
    moving.started()
    if started.display == display {
      still.shows(started.generation)
      cornerStill.shows(started.generation)
    }
    let visit = visits
    let turn = waits.turn
    let fetched = await drawn.still(hidden: stills.cover.takesHidden(parts.last?.region))
    // The visit ended, or another began, or another display was switched to, while the still was fetched: its
    // generation stands on nothing.
    guard visit == visits, turn == waits.turn else {
      return false
    }
    // Only a still whose generation's part is known stands, where that generation of its own session showed it, and
    // only over its own display: a picture of the display before, drawn late, never covers the new one.
    let part = fetched.flatMap { still in
      parts.part(of: still.generation, session: still.session, display: started.display)
    }
    let still = part == nil ? nil : fetched
    stills.stand(
      still?.image,
      region: part?.region,
      qp: still?.qp ?? .zero,
      showed: still?.showed ?? true,
      isNew: part?.session == drawn.session,
      over: metalLayer
    )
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
    // All of the display drawn on the way to a part is judged over that part, so what shows sharp waits for it.
    let standing = stills.cover.standing(
      over: started.region ?? ask.region,
      pixels: { CGFloat($0.width) },
      spans: stage.spans
    )
    let detail = CGFloat(started.width) / max(1, stage.spans(started.region))
    awaitPictures(of: generation, bar: StillSwap.bar(over: standing, detail: detail))
    stage.placed()
    return true
  }

  /// Waits for pictures of `generation` to take the place of what stands for the picture before: the layer comes back,
  /// fading in or at once, as one may, and what lands at a place goes to the Mac again only then, as the person sees
  /// where it lands (``PictureWaits``).
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - bar: The coarsest encoding that may take the still's place (``StillSwap/bar(over:detail:)``); nil for any.
  ///   - stale: A frame of it drawn before, which doesn't count when drawn again, nor does any before it; nil for
  ///     none.
  func awaitPictures(of generation: UInt32, bar: UInt8? = nil, after stale: UInt32? = nil) {
    waits.awaitPictures(of: generation, bar: bar, stale: stale) { [weak self] fades in
      guard let self else {
        return
      }
      stills.firstDrawn(in: metalLayer, fades: fades)
      input.displayShown()
    }
  }

  /// A picture of the generation placed was drawn: the part that shows is asked for, where the Mac was asked for all of
  /// its display first (``WholeFirst``).
  func pictureDrew() {
    askTime.answered(at: elapsed())
    wholeFirst.drew(region)
    tell(next())
  }

  /// A message took the picture's place, as while the Mac is locked, or the picture came back: the stills are let go,
  /// and back, what the Mac is asked for is told afresh (``WholeFirst``).
  func pictureGaveWay() {
    stills.drop()
    if !wholeFirst.isHidden {
      tell(next())
    }
  }

  /// The person asked for the picture again, after the visit said none drew: the Mac is asked, and the wait for it
  /// starts over with every try, for the first picture of the generation placed, or for a start where none is. The
  /// Mac may go on with the same generation, which places nothing new to wait for.
  func askAgain() {
    askForPicture()
    waits.startOver(forStart: true)
  }

  /// Whether pictures are drawn: while they aren't, a wait for one spends no try and asks nothing; drawn again, the
  /// newest is, and a wait under way starts over with every try.
  ///
  /// - Parameter seen: Whether they are.
  func see(_ seen: Bool) {
    guard seen != isSeen else {
      return
    }
    isSeen = seen
    if seen {
      waits.startOver()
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
      cornerStill.hide(hidden)
    }
    if hidden {
      CATransaction.flush()
    }
  }
}
