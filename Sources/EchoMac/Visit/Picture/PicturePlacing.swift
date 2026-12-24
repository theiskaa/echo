import AppKit
import EchoFront
import EchoUI
import EchoWire

/// The generations of the other Mac's picture on the pane, kept in one place: where the layer stands and the size its
/// drawables are, each generation's own; the stills that stand for the picture before until a new generation's
/// pictures take their place; the waits for those pictures and for a display switched to; and the layer and the
/// stills hidden until the window is left out of the picture this Mac shares. Every wait acts only while what it waits
/// for is still the latest generation placed, display and visit. One serves every visit in turn.
final class PicturePlacing {
  /// The stills that stand for pictures no longer drawn.
  let stills = PictureStills()
  /// The picture last drawn, kept for the still that stands while a new generation is on its way.
  let drawn = DrawnPicture()
  /// Asks the other Mac for the picture again, at the size it shows now.
  var askForPicture: () -> Void = {}
  /// Whether what the other Mac is told waits, as during a resize, so asking again would only wait for it too.
  var isHeld: () -> Bool = { false }
  /// Tells the visit no picture drew though the other Mac was asked for it again.
  var noPicture: () -> Void = {}
  /// Told with a generation and the part it shows as its pictures take the place of what stood for the picture before.
  var revealed: (UInt32, Region?) -> Void = { _, _ in }
  /// How many of this Mac's pixels across a part of the display, nil for all, spans where the view rests or will.
  var spans: (Region?) -> CGFloat
  /// Told as a new generation's first picture draws, which answers what was asked of the other Mac.
  var answered: () -> Void = {}
  /// How many times the other Mac is asked for the picture again while a first picture, or a start, doesn't come.
  static let firstPictureTries = 3
  private let picture: PictureView
  private let clock: any Clock<Duration>
  private let reduceMotion: () -> Bool
  /// The part of the display each recent generation showed, by its generation, session and display.
  private(set) var parts = PictureParts()
  /// Counts each generation placed, each display and each visit, so a wait for one acts only while it is the latest.
  private(set) var placings = 0
  // The placing a wait for a display's start began at; nil while none waits.
  private var startAwaited: Int?
  // The display whose generations are placed; nil before one shows in a visit.
  private var display: UInt32?
  private var swapTimer: Task<Void, Never>?
  // Whether the window can be seen, so what is decoded is drawn.
  private var isSeen = true

  /// Creates the placing for the pane's picture, with nothing placed and nothing shown.
  ///
  /// - Parameters:
  ///   - picture: The view the picture is drawn in.
  ///   - clock: What the waits are timed on.
  ///   - reduceMotion: Whether the person asked for less motion, so the layer shows at once.
  init(picture: PictureView, clock: any Clock<Duration>, reduceMotion: @escaping () -> Bool) {
    self.picture = picture
    self.clock = clock
    self.reduceMotion = reduceMotion
    // Until told otherwise, as the view shows now, a zoom under way showing it at another size.
    spans = { picture.scale.pixels(picture.frame(of: $0).size).width * picture.shown.a }
    stills.lie(in: picture.canvas)
  }

  /// Whether the window is left out of the picture this Mac shares for the visit shown, so the picture may show.
  var isLeftOut: Bool {
    stills.isLeftOut
  }

  /// Whether the picture is covered from a viewer controlling this Mac: of this visit and of any after, until told
  /// otherwise. What comes meanwhile is drawn all the same, so the picture is as it is now the moment it shows.
  var isCovered: Bool {
    get { stills.isCovered }
    set { stills.covered(newValue, over: picture.metalLayer) }
  }

  /// The part of the display the pictures drawn now show, as shares of it; nil before a generation is placed.
  var drawnShare: CGRect? {
    picture.placed.map { PictureParts.share($0.region) }
  }

  /// What shows of the picture now, and the part of the display it shows: the generation whose pictures took the
  /// place of what stood for the picture before, or, while a generation placed waits for its pictures, the one the
  /// still standing for it is of; nil while neither shows.
  private(set) var shown: (generation: UInt32, region: Region?)?

  /// The part of the display that shows a picture now (``shown``), as shares of it; nil while none does.
  var shownShare: CGRect? {
    shown.map { PictureParts.share($0.region) }
  }

  /// The generation placed now and the part it shows, while its first picture is still to draw; nil for none.
  var awaitedPart: (generation: UInt32, region: Region?)? {
    guard let last = parts.last, drawn.awaitsFirst(of: last.generation) else {
      return nil
    }
    return (last.generation, last.region)
  }

  /// A visit begins, or the one shown ends: nothing placed, drawn, kept or awaited stays, a still made meanwhile
  /// stands on nothing, and the layer and its stills hide until the window is left out for the next.
  func startOver() {
    placings &+= 1
    swapTimer?.cancel()
    swapTimer = nil
    startAwaited = nil
    display = nil
    shown = nil
    parts.forget()
    drawn.forget()
    stills.forget(over: picture.metalLayer)
    stills.leftOut(false, over: picture.metalLayer)
    picture.placed = nil
  }

  /// The window is left out of the picture this Mac shares: the picture shows, unless its first picture is awaited.
  func leftOut() {
    stills.leftOut(true, over: picture.metalLayer)
  }

  /// A new session began, whose Mac numbers its pictures afresh, told apart from the session before's as its gate
  /// stood: the stills stand until its first picture shows fully, and a wait for a picture under way starts over with
  /// every try.
  func newSession() {
    stills.carryOn()
    waitAfresh(forStart: false)
  }

  /// The person asked for the picture again: the other Mac is asked, and the wait for it starts over with every try.
  func askAgain() {
    askForPicture()
    waitAfresh(forStart: true)
  }

  /// The display shown, once known: switched from another, every picture of the one before goes and the layer hides
  /// until the new display's first picture is drawn, the other Mac asked again while it starts none.
  ///
  /// - Parameter display: The display.
  func show(display: UInt32) {
    let before = self.display
    self.display = display
    guard let before, before != display else {
      return
    }
    placings &+= 1
    swapTimer?.cancel()
    shown = nil
    parts.forget()
    drawn.forget()
    stills.blank(over: picture.metalLayer)
    picture.placed = nil
    awaitStart()
  }

  /// Whether the window can be seen: while it can't, nothing is drawn, so a wait for a picture spends no try and asks
  /// nothing; seen again, the picture kept is drawn, and a wait under way starts over with every try.
  ///
  /// - Parameter visible: Whether it can be seen.
  func see(_ visible: Bool) {
    guard visible != isSeen else {
      return
    }
    isSeen = visible
    if visible {
      waitAfresh(forStart: false)
    }
  }

  /// The stills stand where they show in the picture as laid out now.
  func place() {
    stills.place(picture.frame(of:), region: picture.placed?.region)
  }

  /// A new generation of the picture started: one of a display other than the one shown is never placed, and its
  /// pictures never go. One placed stands the layer over the part it shows, its drawables at the generation's pixels,
  /// before any of its pictures may go, and until they take its place a still of the last picture shown stands where
  /// that showed, over the last picture of the whole display, the layer waiting behind them: a picture as fine as what
  /// stands, judged at the zoom the view rests at, takes its place, for at most ``Motion/sharpenWait`` after the first
  /// (``StillSwap``). A picture of the generation before that never showed stands no still: what stood for it stays.
  /// One whose display or visit changed while the still was made isn't placed.
  ///
  /// - Parameter started: The generation.
  /// - Returns: Whether it was placed, so its pictures may go.
  func started(_ started: StreamStarted) async -> Bool {
    if let display, started.display != display {
      return false
    }
    let placing = placings
    let hidden = drawn.hides
    let fetched = await drawn.still()
    // Another visit, display or generation came while the still was made: this one stands on nothing.
    guard placing == placings else {
      return false
    }
    // Only a still whose generation's part is known stands, where that generation of its own session showed it.
    let part = fetched.flatMap { still in
      parts.part(of: still.generation, session: still.session, display: started.display)
    }
    let still = part == nil ? nil : fetched
    stills.stand(
      still?.image,
      region: part?.region,
      qp: still?.qp ?? .zero,
      over: picture.metalLayer,
      frame: picture.frame(of:)
    )
    // What stood for a picture that never showed stays, and so does what it showed.
    if fetched != nil || !hidden {
      shown = still.flatMap { still in part.map { (still.generation, $0.region) } }
    }
    parts.started(started, session: drawn.session)
    picture.placed = (started.region, CGSize(width: Int(started.width), height: Int(started.height)))
    picture.layoutSubtreeIfNeeded()
    place()
    placings &+= 1
    startAwaited = nil
    let standing = stills.cover.standing(over: started.region, pixels: { CGFloat($0.width) }, spans: spans)
    let detail = CGFloat(started.width) / max(1, spans(started.region))
    awaitPictures(of: started.generation, showing: started.region, bar: StillSwap.bar(over: standing, detail: detail))
    return true
  }

  // Waits for pictures of `generation` to take the place of what stands for the picture before: the layer fades in, or
  // shows at once, as one may, at most ``Motion/sharpenWait`` after the first, and the other Mac is asked again while
  // the first doesn't come. It acts only until another generation is placed, or the display or the visit changes.
  private func awaitPictures(of generation: UInt32, showing region: Region?, bar: UInt8?) {
    let placed = placings
    swapTimer?.cancel()
    drawn.await(generation, bar: bar) { [weak self] in
      guard let self, placings == placed else {
        return
      }
      answered()
      waitForSharpening(generation, placed: placed)
    } drawn: { [weak self] fades in
      guard let self, placings == placed else {
        return
      }
      answered()
      swapTimer?.cancel()
      stills.firstDrawn(in: picture.metalLayer, fades: fades && !reduceMotion())
      shown = (generation, region)
      revealed(generation, region)
    }
    awaitFirstPicture(generation, placed: placed, tries: Self.firstPictureTries)
  }

  // A generation placed waits at most ``Motion/firstPictureWait`` for its first picture: with none drawn by then the
  // other Mac is asked again, and the wait starts over, a few times at most, after which the visit says no picture
  // drew. The layer stays hidden all the while: what it holds is of the generation before, at another place.
  private func awaitFirstPicture(_ generation: UInt32, placed: Int, tries: Int) {
    swapTimer = after(Motion.firstPictureWait) { placing in
      guard placing.placings == placed, placing.drawn.awaitsFirst(of: generation) else {
        return
      }
      placing.waitedForPicture(tries: tries) {
        placing.awaitFirstPicture(generation, placed: placed, tries: $0)
      }
    }
  }

  // A display switched to waits at most ``Motion/firstPictureWait`` for the other Mac to start its picture: with none
  // placed by then it is asked again, a few times at most, after which the visit says no picture drew.
  private func awaitStart(tries: Int = PicturePlacing.firstPictureTries) {
    startAwaited = placings
    swapTimer = after(Motion.firstPictureWait) { placing in
      guard placing.placings == placing.startAwaited else {
        return
      }
      placing.waitedForPicture(tries: tries) {
        placing.awaitStart(tries: $0)
      }
    }
  }

  // A wait for a picture under way starts over with every try: for the first picture of the generation awaited, or,
  // with none placed, for a start, there only where `forStart` or a display switched to waits for one.
  private func waitAfresh(forStart: Bool) {
    if parts.isEmpty {
      if forStart || startAwaited != nil {
        swapTimer?.cancel()
        awaitStart()
      }
    } else if let generation = drawn.now().awaited, drawn.awaitsFirst(of: generation) {
      swapTimer?.cancel()
      awaitFirstPicture(generation, placed: placings, tries: Self.firstPictureTries)
    }
  }

  // A wait for a picture ended with none: while what is told is held, an ask would only wait for the hold, and while
  // the window can't be seen nothing is drawn, so the wait starts over with no try spent; else the other Mac is asked
  // again and the wait starts over with one fewer, and with none left the visit says no picture drew.
  private func waitedForPicture(tries: Int, again: (Int) -> Void) {
    if isHeld() || !isSeen {
      again(tries)
    } else if tries > 0 {
      askForPicture()
      again(tries - 1)
    } else {
      noPicture()
    }
  }

  // The first picture of a generation that waits for sharper ones was drawn: it waits at most ``Motion/sharpenWait``
  // more.
  private func waitForSharpening(_ generation: UInt32, placed: Int) {
    swapTimer?.cancel()
    swapTimer = after(Motion.sharpenWait) { placing in
      guard placing.placings == placed else {
        return
      }
      placing.drawn.enough(generation)?()
    }
  }

  // Acts after `wait` on the clock, unless cancelled first or the placing is gone.
  private func after(_ wait: Duration, then: @escaping @MainActor (PicturePlacing) -> Void) -> Task<Void, Never> {
    // Unstructured: a wait that acts only while the placing stands; whoever keeps it cancels it as what it serves goes.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      then(self)
    }
  }

}
