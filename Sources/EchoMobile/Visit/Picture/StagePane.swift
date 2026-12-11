import CoreGraphics
import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Observation
import QuartzCore

/// Where every visit's picture shows on this device, as the Mac's picture pane is there: the layer that outlives each
/// visit, what the stage's view (``StageView``) reads, and when the Mac is told the stage's size. It tells the size
/// once per size, and nothing while held: as the keys row comes or goes the picture fits its room afresh, and as the
/// device turns the stage is laid out afresh, and the size the stage ends at is told once the room has stayed as it is
/// for ``Motion/roomSettle``. It keeps the zoom and the middle of what shows, asks the Mac for only the part that shows
/// once a zoom settles (``RegionAsk``), stands the layer over the part each generation shows, and keeps the zoom for
/// each of the Mac's displays as the visit leaves it, opening there the next time.
@Observable
final class StagePane {
  /// The size in pixels of the display whose picture shows, which gives the picture its shape: known once the Mac says
  /// which display it shows, kept while a dropped or paused link is tried again, and nil once the visit ends.
  private(set) var shape: CGSize?
  /// How large the picture shows: Fit, or zoomed between Fit and the most.
  private(set) var zoom = StageZoom.fit
  /// Fit, or 100% for any zoom past Fit, as the window's controls name the two.
  var scale: ViewerScale {
    zoom.scale
  }
  /// The middle of what shows while zoomed, as shares of the display, kept as the picture scrolls; nil for the
  /// picture's top left.
  @ObservationIgnored private(set) var middle: CGPoint?
  /// The part of the display the pictures drawn now show, as the Mac said as their generation started; nil for all of
  /// it.
  @ObservationIgnored private(set) var region: Region?
  /// Stands the layer over the part the pictures drawn now show, at once, while a stage shows the pane.
  @ObservationIgnored var placed: () -> Void = {}
  /// The size in pixels of the pictures drawn now, which the layer draws them at; nil until a generation started.
  @ObservationIgnored private(set) var pictures: CGSize?
  /// The picture last drawn on the layer, which a new generation stands a still of where it showed.
  @ObservationIgnored let drawn = DrawnPicture()
  /// Stands a still of the picture drawn until now where it showed, if there is one, the part of the display it shows
  /// given, and hides the layer behind it until the new generation's pictures take its place, while a stage shows the
  /// pane: how many of the screen's pixels across the still spans at the zoom shown, none without a stage.
  @ObservationIgnored var standStill: (CGImage?, Region?) -> CGFloat = { _, _ in .zero }
  /// The new generation's pictures take the still's place: the layer comes back over it.
  @ObservationIgnored var firstDrawn: () -> Void = {}
  /// Lets go of every still, as the display or the visit they were of goes.
  @ObservationIgnored var stillsGone: () -> Void = {}
  /// Reads the zoom kept for a display of the visit's Mac, by its number; set once its visits' runner attaches.
  @ObservationIgnored var keptZoom: (UInt32) -> KeptZoom? = { _ in nil }
  /// Keeps the zoom for a display of the visit's Mac, or forgets it, at Fit; set once its visits' runner attaches.
  @ObservationIgnored var keepZoom: (UInt32, KeptZoom?) -> Void = { _, _ in }
  /// Zooms the picture to a zoom on the settle spring, as the stage that shows it does, saying what it did with it
  /// (``StageZoomAnswer``).
  @ObservationIgnored var zoomAsked: (StageZoom) -> StageZoomAnswer = { _ in .noStage }
  /// Told as a finger panning the picture has rested for ``Motion/fingerRest``.
  @ObservationIgnored var rested: () -> Void = {}
  // The wait for a panning finger to rest: one at a time, which waits on while the finger moved since it began.
  @ObservationIgnored private var restTimer: Task<Void, Never>?
  /// The zoom to type, and what it comes back to.
  @ObservationIgnored var typingZoom = TypingZoom()
  /// Keeps the zoom to type for the device as the person pinches another while typing.
  @ObservationIgnored var keepTypingZoom: (CGFloat) -> Void = { _ in }
  /// When the view follows the caret.
  @ObservationIgnored var caretFollow = CaretFollow()
  /// The caret, as shares of the display, as the Mac last told it; nil where the app won't say.
  @ObservationIgnored var caret: CGRect?
  /// Zooms on the settle spring to a zoom about a middle, as shares of the display, as the keyboard comes or goes,
  /// where a stage shows the picture, saying what it did with it (``StageZoomAnswer``).
  @ObservationIgnored var zoomToType: (StageZoom, CGPoint) -> StageZoomAnswer = { _, _ in .noStage }
  /// Moves the view the least that keeps the caret, as shares of the display, in sight, where a stage shows it.
  @ObservationIgnored var followCaret: (CGRect) -> Void = { _ in }
  /// Whether Echo's keyboard was up over the picture while controlling, as last seen, so each change is told once.
  @ObservationIgnored var keyboardUp = false
  /// Whether the keyboard goes now because focus left a field, rather than by the person.
  @ObservationIgnored var focusHides = false
  // The longest a new generation waits for the pictures that sharpen its key frame.
  @ObservationIgnored private var swapTimer: Task<Void, Never>?
  // The part of the display each of the last few generations showed, newest last, so a still of a picture stands where
  // its own generation showed it.
  @ObservationIgnored private var parts: [(generation: UInt32, region: Region?)] = []
  // How many generations' parts are kept.
  private static let partsKept = 4
  // When a panning finger last moved, as time since the pane was made on its clock.
  @ObservationIgnored private var lastMove = Duration.zero
  // The time since the pane was made, on its clock.
  @ObservationIgnored private let elapsed: () -> Duration
  /// The visit as its window draws it, while one is under way.
  private(set) var chrome: ViewerChromeState?
  /// What the stage says over the visit's picture now: the control note, the gesture tip in its place, and the line
  /// about how the scene last left while it plays at the picture's foot.
  private(set) var lines = StageLines()
  /// The tip over the keys row, about pasting without being asked or about the middle's keys scrolling, while it shows.
  private(set) var rowTip: KeyRowTip?
  /// The key first in view where the keys row's middle rests, kept for the visit; nil for its start.
  private(set) var middleStart: KeyRowKey?
  /// How the keys row last laid out at its width.
  private var rowMode: KeyRowMode?
  /// How wide the keys row last laid out, which Customize Keys shows it at; nil before it first showed.
  private(set) var rowWidth: CGFloat?
  /// How far the picture's card rises at Fit, in points, clear of a keyboard; none with the keys row alone, which the
  /// picture's room ends above, and none at 100%, where the picture already fills its room.
  private(set) var lift: CGFloat = 0
  /// How much of the stage what stands over the picture's room covers: the bar at its top, the keys row and the
  /// keyboard at its foot. At 100% the stage fills the whole room, under the bar, and the row and the keyboard cover
  /// its foot; at Fit the stage is the picture, standing above the row as it fits and risen by the lift, so only a
  /// keyboard that reaches it covers its foot, and the bar its top once it has risen under it.
  private(set) var covered: (top: CGFloat, bottom: CGFloat) = (0, 0)
  /// The shown display's size in the Mac's points, which a finger's scroll is scaled to; nil until the Mac says.
  private(set) var points: CGSize?
  /// The Mac's pointer's shape, which Trackpad mode draws: handed to the stage as it changes, outside what the window
  /// observes, so a shape changing never draws the stage again.
  @ObservationIgnored private(set) var pointerShape = PointerShape.arrow
  /// Receives the Mac's pointer's shape as it changes, while a stage shows the pane.
  @ObservationIgnored var shapes: (PointerShape) -> Void = { _ in }
  /// Reads the person's pick of how fingers point on the visit's Mac, if they made one, set once its visits' runner
  /// attaches.
  @ObservationIgnored var picked: () -> TouchMode? = { nil }
  /// Reads how the person chose in Settings that fingers point on a Mac they picked no way for, if they chose; set
  /// once its visits' runner attaches.
  @ObservationIgnored var preferred: () -> TouchMode? = { nil }
  /// Reads whether a finger's hold gives a light tap as its button goes down: where the device plays haptics and the
  /// person keeps them on, as the keys row's keys do.
  @ObservationIgnored var haptics: () -> Bool = { true }
  /// The layer the picture is drawn into.
  @ObservationIgnored let metalLayer = CAMetalLayer()
  /// Where the person's keys, clicks and scrolls on the stage go.
  @ObservationIgnored let input: StageInput
  /// What the stage tells whoever runs its visits, set once they attach.
  @ObservationIgnored var events = StageEvents.none {
    didSet { input.events = events }
  }
  @ObservationIgnored private let clock: any Clock<Duration>
  // What the Mac is told of the stage's size: its pixels on the display shown, once per size, nothing while held.
  @ObservationIgnored private var report = ViewportReport()
  @ObservationIgnored private var pixels = CGSize.zero
  @ObservationIgnored private var display: UInt32?
  // Whether a new shape waits for the stage to lay out at it, so the size it ends at is the one told.
  @ObservationIgnored private var reshaping = false
  // When the control note shows, and the wait before it fades.
  @ObservationIgnored private var noteRule = ControlNoteRule()
  @ObservationIgnored private var noteTimer: Task<Void, Never>?
  // The wait before the switch line is let go, once it has played.
  @ObservationIgnored private var lineTimer: Task<Void, Never>?
  // The wait before the paste tip goes.
  @ObservationIgnored private var rowTipTimer: Task<Void, Never>?
  // The picture's room and what stands at its foot, as the window last measured them.
  @ObservationIgnored private var room: PictureRoom?
  // The wait for the picture's room to stay as it is, once the keys row came or went.
  @ObservationIgnored private var settleTimer: Task<Void, Never>?
  // The window's size as the stage last laid out in it, which tells a turn.
  @ObservationIgnored private var window = CGSize.zero
  // The wait for the stage to stay at one size, once the device turned.
  @ObservationIgnored private var turnTimer: Task<Void, Never>?
  // When a fold of the device's hinge holds the viewport, and the wait for it to end.
  @ObservationIgnored private var foldHold = FoldHold()
  @ObservationIgnored private var foldTimer: Task<Void, Never>?
  // The wait for the Mac's focus to settle, which a newer focus or a new session cancels.
  @ObservationIgnored private var focusTimer: Task<Void, Never>?
  /// Where the person last worked on the picture, as a share of its width and height: where they last clicked, which
  /// the on-screen keyboard's marks stand by.
  @ObservationIgnored private(set) var place: CGPoint?
  // How fingers point on a Mac the person never picked a way for, worked out once a visit.
  @ObservationIgnored private var pointing = TouchModeDefault()
  // Whether the gesture tip waits for the control note to go, the wait before it goes itself, and what is told as it
  // shows.
  @ObservationIgnored private var tipWaits = false
  @ObservationIgnored private var gestureTipTimer: Task<Void, Never>?
  @ObservationIgnored private var tipPlayed: (() -> Void)?
  // What is asked of the Mac for the picture, and whether a zoom moves, which asks nothing new until it settles.
  @ObservationIgnored private var ask = RegionAsk()
  @ObservationIgnored private var zooming = false
  // A zoom asked while the stage's own moved, asked again once that one rests.
  @ObservationIgnored private var waitingZoom: ((StagePane) -> Void)?
  // Counts the visits begun and ended, so work that awaited across one's end drops what it was to do.
  @ObservationIgnored private var visits = 0
  // The display the zoom is kept for, which outlasts a pause, when the visit forgets its display until the Mac says it
  // again.
  @ObservationIgnored private var zoomDisplay: UInt32?
  // The middle of the display, where a zoom no place asks about goes.
  static let centre = CGPoint(x: 0.5, y: 0.5)

  /// Creates the pane, its layer set as the Mac's is.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What the control note, the switch line, the Mac's focus settling and key repeats are timed on.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  init(
    clipboard: MobileClipboard,
    choice: @escaping () -> KeyboardChoice,
    clock: any Clock<Duration>,
    hardwareKeyboard: Bool = false
  ) {
    self.clock = clock
    elapsed = Self.stopwatch(clock)
    input = StageInput(clipboard: clipboard, choice: choice, clock: clock, hardwareKeyboard: hardwareKeyboard)
    PictureLayer.setUp(metalLayer)
    followTyping()
  }

  isolated deinit {
    noteTimer?.cancel()
    lineTimer?.cancel()
    rowTipTimer?.cancel()
    gestureTipTimer?.cancel()
    settleTimer?.cancel()
    turnTimer?.cancel()
    foldTimer?.cancel()
    focusTimer?.cancel()
    restTimer?.cancel()
    swapTimer?.cancel()
  }

  /// The picture's Fit as a zoom, in screen points for each of the Mac's points, in the room it fits at Fit; nil until
  /// the room and the display's points are known.
  var fit: CGFloat? {
    guard let room, let points, points.width > 0 else {
      return nil
    }
    let frame = PictureFit.frame(display: points, in: room.fitting, top: true)
    return frame.width > 0 ? frame.width / points.width : nil
  }

  /// Where the picture's view will stand on the stage at a zoom, and how much of it shows uncovered: past Fit, the
  /// whole room less what covers its foot; at Fit, the picture fitted at the room's top. Nil until the room and the
  /// display's shape are known.
  ///
  /// - Parameter zoom: The zoom.
  /// - Returns: The frame, and the size of what shows.
  func stands(at zoom: StageZoom) -> (frame: CGRect, shown: CGSize)? {
    guard let room, let shape else {
      return nil
    }
    guard zoom != .fit else {
      let frame = PictureFit.frame(display: shape, in: room.fitting, top: true)
      return (frame, frame.size)
    }
    let whole = room.whole
    let shown = CGSize(width: whole.width, height: max(.zero, whole.height - room.foot))
    return (CGRect(origin: .zero, size: whole), shown)
  }

  /// The zoom's size past Fit, in screen points for each of the Mac's points; nil at Fit.
  var zoomed: CGFloat? {
    zoom == .fit ? nil : zoom.value(fit: fit ?? .zero)
  }

  /// A zoom began, by fingers, a trackpad, a key, a menu or VoiceOver: nothing new is asked of the Mac until it
  /// settles.
  func zoomBegan() {
    zooming = true
  }

  /// A zoom comes to rest at `zoom`, or is let go to come to rest there, about `middle`.
  ///
  /// - Parameters:
  ///   - zoom: The zoom.
  ///   - middle: The middle of what shows there, as shares of the display.
  func zoomed(to zoom: StageZoom, middle: CGPoint) {
    zooming = false
    take(zoom, middle: middle)
  }

  /// Zooms a step in or out (``StageZoom/step(from:fit:in:)``), on the settle spring where a stage shows the picture,
  /// about what it zooms such a step about.
  ///
  /// - Parameter zoomingIn: Whether in, else out.
  /// - Returns: Whether the zoom is known, so a step could be taken.
  @discardableResult
  func step(in zoomingIn: Bool) -> Bool {
    guard let fit else {
      return false
    }
    let zoom = StageZoom.step(from: zoomed ?? fit, fit: fit, in: zoomingIn)
    if zoom != self.zoom {
      answered(zoomAsked(zoom), zoom, middle: middle ?? Self.centre) { $0.step(in: zoomingIn) }
    }
    return true
  }

  /// Whether the zoom is between Fit and 100%, or past it, so neither of the two shows chosen.
  var between: Bool {
    zoom != .fit && zoom != .zoomed(1)
  }

  /// A zoom under way stopped before it settled, or a finger caught its settle: nothing waits for it, and a zoom asked
  /// meanwhile is let go.
  func zoomStopped() {
    zooming = false
    waitingZoom = nil
  }

  /// The stage's zoom came to rest: a zoom asked while it moved is asked again.
  func zoomRested() {
    let waiting = waitingZoom
    waitingZoom = nil
    waiting?(self)
  }

  /// Takes what the stage said to a zoom asked of it: with no stage the pane takes `zoom` about `middle` at once, and
  /// while the stage's own zoom moves `again` asks once it rests.
  ///
  /// - Parameters:
  ///   - answer: What the stage said.
  ///   - zoom: The zoom asked.
  ///   - middle: The middle of what shows there, as shares of the display.
  ///   - again: Asks again.
  func answered(
    _ answer: StageZoomAnswer,
    _ zoom: StageZoom,
    middle: CGPoint?,
    again: @escaping (StagePane) -> Void
  ) {
    waitingZoom = nil
    switch answer {
    case .zooms:
      break
    case .busy:
      waitingZoom = again
    case .noStage:
      take(zoom, middle: middle)
    }
  }

  /// A finger panning the picture moved: once it rests for ``Motion/fingerRest``, the stage is told. A move only notes
  /// when it was; one wait is under way at a time, so no move of a pan starts one of its own.
  func panMoved() {
    lastMove = elapsed()
    if restTimer == nil {
      waitForRest(Motion.fingerRest)
    }
  }

  /// The picture scrolled: what shows has its middle there now.
  ///
  /// - Parameter middle: The middle of what shows, as shares of the display.
  func scrolled(to middle: CGPoint) {
    self.middle = middle
  }

  /// What of the display the stage shows, or will once it comes to rest, as a pan's coast or a zoom's settle is let
  /// go, or a finger rests: the Mac is asked for it, as ``RegionAsk`` says.
  ///
  /// - Parameters:
  ///   - part: The part, as shares of the display; nil at Fit.
  ///   - pixels: The pixels all of the display takes at that zoom.
  ///   - zoom: The zoom's size; nil at Fit.
  ///   - heading: Which way the view is pushed or glides, across and down, by sign; none for none.
  func shows(_ part: CGRect?, pixels: CGSize, zoom: CGFloat?, heading: CGPoint = .zero) {
    if ask.ask(shown: part, zoom: zoom ?? .zero, picture: pixels, settled: true, heading: heading) {
      tell(next())
    }
  }

  /// A new generation of the Mac's picture started: the layer stands over the part it shows before its pictures draw,
  /// at their own pixels, so each of the Mac's pixels lands where the pictures before showed it. Until its pictures
  /// take its place, a still of the last picture before stands where that showed, and the layer waits behind it, so
  /// it never shows the picture before at the new place: its first picture takes the place of a still magnified past
  /// its pixels, and the pictures that sharpen its key frame that of a sharp one, for at most ``Motion/sharpenWait``
  /// after the first (``StillSwap``).
  ///
  /// - Parameter started: The generation.
  func started(_ started: StreamStarted) async {
    let visit = visits
    let fetched = await drawn.still()
    // The visit ended, or another began, while the still was fetched: its generation stands on nothing.
    guard visit == visits else {
      return
    }
    // Only a still whose generation's part is known stands, where that generation showed it.
    let part = fetched.flatMap { still in parts.last { $0.generation == still.generation } }
    let still = part == nil ? nil : fetched
    let spans = standStill(still?.image, part?.region)
    parts.append((started.generation, started.region))
    parts.removeFirst(max(.zero, parts.count - Self.partsKept))
    region = started.region
    pictures = CGSize(width: Int(started.width), height: Int(started.height))
    let generation = started.generation
    let wanted = still.map { StillSwap.pictures(still: CGFloat($0.image.width), spans: spans) } ?? 1
    swapTimer?.cancel()
    drawn.await(generation, pictures: wanted) { [weak self] in
      self?.waitForSharpening(generation)
    } drawn: { [weak self] in
      self?.swapTimer?.cancel()
      self?.firstDrawn()
    }
    placed()
  }

  // The first picture of a generation that waits for the pictures that sharpen it was drawn: it waits at most
  // ``Motion/sharpenWait`` more.
  private func waitForSharpening(_ generation: UInt32) {
    swapTimer?.cancel()
    swapTimer = after(Motion.sharpenWait) { pane in
      pane.drawn.enough(generation)?()
    }
  }

  /// The Mac's pointer is in this shape now.
  ///
  /// - Parameter shape: Its shape.
  func showPointer(_ shape: PointerShape) {
    guard shape != pointerShape else {
      return
    }
    pointerShape = shape
    shapes(shape)
  }

  /// The tip about the Mac trackpad's gestures shows, in the control note's place and for as long: after the control
  /// note while that shows, at once otherwise, and only while the person controls the Mac.
  ///
  /// - Parameter shown: Told once the tip shows; never if control stops or the visit ends first.
  func showGestureTip(then shown: @escaping () -> Void) {
    tipPlayed = shown
    if lines.noteShown {
      tipWaits = true
    } else {
      playGestureTip(after: .zero)
    }
  }

  /// Fingers point as the person, or the room, picked on the visit's Mac.
  ///
  /// - Parameter mode: Touch or Trackpad.
  func pick(_ mode: TouchMode) {
    if input.touchMode != mode {
      input.touchMode = mode
    }
  }

  /// Plays the line about how the scene left at the picture's foot. Once it has played it is let go, so the line
  /// there, should it play again in this visit, is the control shortcut's.
  func play(_ line: SwitchHint) {
    lines.switchLine = line
    lines.plays += 1
    lineTimer?.cancel()
    // The line is let go once it has played; a new line or the visit ending cancels the wait.
    lineTimer = after(Motion.hintLength) { $0.lines.switchLine = nil }
  }

  /// The control hint plays again at the picture's foot, as a touch or a click while watching asks.
  func replayHint() {
    lines.plays += 1
  }

  /// Shows a tip over the keys row, for as long as it takes to read.
  ///
  /// - Parameter tip: The tip.
  func showRowTip(_ tip: KeyRowTip) {
    rowTip = tip
    rowTipTimer?.cancel()
    // The tip goes once it has been read; showing it again, its button or the visit ending cancel the wait.
    rowTipTimer = after(Motion.tipLength) { $0.rowTip = nil }
  }

  /// The tip over the keys row goes, as its button took the person to Settings or the visit ended.
  func hideRowTip() {
    rowTipTimer?.cancel()
    rowTipTimer = nil
    rowTip = nil
  }

  /// The keys row's middle came to rest with `key` first in view, kept for the visit.
  ///
  /// - Parameter key: The key; nil for its start.
  func middleRests(at key: KeyRowKey?) {
    middleStart = key
  }

  /// The keys row laid out anew at its width: where it changes between fitting and scrolling, or the left card joins
  /// the middle or leaves it, the middle goes back to its start.
  ///
  /// - Parameters:
  ///   - mode: How it laid out.
  ///   - width: How wide.
  func rowLaidOut(_ mode: KeyRowMode, width: CGFloat) {
    rowWidth = width
    if mode != rowMode {
      rowMode = mode
      middleStart = nil
    }
  }

  /// A visit begins, or carries on after a pause: it tells its size afresh once the Mac says which display it shows.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: VisitInput) {
    self.input.begin(input)
    newVisit()
  }

  /// The visit ended: the zoom to type ends, the zoom is kept for the display shown, the picture has its whole room
  /// again, at Fit, and nothing is told until a display of the next.
  func end() {
    endTypingZoom()
    keep()
    zoomDisplay = nil
    shape = nil
    chrome = nil
    input.end()
    hideNote()
    noteRule.newVisit()
    lineTimer?.cancel()
    lines.switchLine = nil
    hideRowTip()
    middleStart = nil
    _ = endReshaping()
    _ = endSettling()
    newVisit()
    zoom = .fit
    middle = nil
    region = nil
    pictures = nil
    parts = []
    drawn.forget()
    stillsGone()
    ask.forget()
    zooming = false
    waitingZoom = nil
    place = nil
    points = nil
    pointing = TouchModeDefault()
    tipWaits = false
    hideGestureTip()
    restand()
  }

  /// A new session began, which knows no size yet, and whose first focus only says where things stand.
  func newSession() {
    report.newSession()
    focusTimer?.cancel()
    input.fieldKeyboard.startOver()
  }

  /// The Mac's focus as it is now, while the stage wants it: the on-screen keyboard comes or goes once it settles, as
  /// ``FieldKeyboard`` says, by changing only the input's typing, and is for a password at once whenever the field the
  /// app names is one. Coming, it keeps the caret clear, as the place the person works. A zoomed view follows the
  /// caret while the person types.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    guard input.focusWanted else {
      return
    }
    caretHeard(focus.caret)
    if focus.field != .unknown {
      input.secret = focus.field == .secret
    }
    guard let wait = input.fieldKeyboard.heard(focus, at: input.elapsed()) else {
      return
    }
    focusTimer?.cancel()
    focusTimer = after(wait) { $0.settleFocus(caret: focus.caret) }
  }

  /// The Mac shows `display`, which gives the picture its shape. A shape new to the stage is laid out first, and the
  /// size the stage ends at is told then: the stage's last size would ask the Mac for a picture it doesn't fit. A
  /// display other than the one shown keeps the zoom of the one before, and opens at its own kept zoom, else at Fit.
  func show(display: DisplayInfo) {
    let other = display.id != zoomDisplay
    if other {
      keep()
      ask.forget()
      region = nil
      zoomDisplay = display.id
      drawn.forget()
      stillsGone()
    }
    let pixels = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    let points = CGSize(width: Int(display.pointWidth), height: Int(display.pointHeight))
    if points != self.points {
      self.points = points
    }
    if pixels != shape {
      shape = pixels
      if !reshaping {
        reshaping = true
        report.hold(.fitting)
      }
      restand()
    }
    self.display = display.id
    if other {
      let kept = keptZoom(display.id)
      let zoom = kept.map { kept in fit.map { StageZoom(kept.zoom, fit: $0) } ?? .zoomed(kept.zoom) }
      take(zoom ?? .fit, middle: kept?.middle)
    }
    tell(next())
  }

  /// Fit, or 100%, as the person or the visit asks, on the settle spring where a stage shows the picture: Fit, and
  /// 100% from Fit, about the middle of what shows; a zoom already past Fit stays as it is.
  ///
  /// - Parameter scale: Which.
  func show(scale: ViewerScale) {
    guard scale != self.scale else {
      return
    }
    ask(scale)
  }

  /// The person asks for Fit or 100%, from the bar, a menu or its key: the picture zooms there from any zoom, on the
  /// settle spring where a stage shows the picture.
  ///
  /// - Parameter scale: Which.
  func ask(_ scale: ViewerScale) {
    let zoom = scale == .fit ? StageZoom.fit : .zoomed(1)
    guard zoom != self.zoom else {
      return
    }
    answered(zoomAsked(zoom), zoom, middle: scale == .fit ? nil : place ?? Self.centre) { $0.ask(scale) }
  }

  /// The window measured the picture's room and what stands at its foot. As the keys row comes or goes the picture
  /// fits its room afresh, gliding there: nothing is told meanwhile, and the size the stage ends at is told once the
  /// room has stayed as it is for ``Motion/roomSettle``, so a row that comes and goes again at once tells nothing.
  ///
  /// - Parameter room: The room, in points.
  func room(_ room: PictureRoom) {
    guard room != self.room else {
      return
    }
    let rowMoved = self.room.map { $0.row != room.row } ?? false
    self.room = room
    if rowMoved {
      settle()
    }
    // A zoom at or under the room's Fit, as after a turn, is Fit.
    if case .zoomed(let value) = zoom, let fit, value <= fit {
      take(.fit, middle: nil)
    }
    restand()
    settlePointing()
  }

  /// The person clicked `point` of the picture: the place they work at, which the picture keeps clear of a keyboard
  /// over its room's foot. Only a click, never the pointer passing, so the picture doesn't creep under a pointer
  /// resting near the keyboard.
  ///
  /// - Parameters:
  ///   - point: Where, in the picture's own points from its top left.
  ///   - picture: The picture's size.
  func place(_ point: CGPoint, in picture: CGSize) {
    guard picture.width > 0, picture.height > 0 else {
      return
    }
    place = CGPoint(x: point.x / picture.width, y: point.y / picture.height)
    restand()
  }

  /// The visit as its window draws it now, which routes its input. The control note shows as control first begins in
  /// the visit, and goes as control stops.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    if chrome != self.chrome {
      self.chrome = chrome
    }
    input.draw(chrome)
    settlePointing()
    if noteRule.drawn(chrome, hasScreen: false) {
      showNote()
    } else if !ControlNoteRule.shows(chrome) {
      tipWaits = false
      hideNote()
      hideGestureTip()
    }
  }

  /// Whether something is over the picture, so nothing goes to the Mac meanwhile.
  ///
  /// - Parameter covered: Whether it is.
  func cover(_ covered: Bool) {
    input.cover(covered)
  }

  /// The picture is asked for again, at the same size.
  func askForPicture() {
    report.ask()
    tell(next())
  }

  /// The stage laid out, at the size it asks the Mac for: a new shape waiting for it is told now. A turn of the window
  /// it is in, from taller than wide to wider than tall or back, holds the viewport, and each size the stage is laid
  /// out at meanwhile waits afresh, so a turn tells the Mac one size once the stage has stayed at it for
  /// ``Motion/roomSettle``, whatever order the room's change and the stage's layout come in. A window the person
  /// resizes by hand past square is no turn: its size is told as the resizing ends. On a device with a hinge a window
  /// that changes size is held the same way, as a fold lays it out for another display (``FoldHold``).
  ///
  /// - Parameters:
  ///   - pixels: The size in pixels the Mac is asked for all of its display.
  ///   - window: The size of the window the stage is in, in points.
  ///   - shown: What of the display shows, as shares of it; nil at Fit. The Mac is asked for that part as
  ///     ``RegionAsk`` says.
  func resize(_ pixels: CGSize, window: CGSize, shown: CGRect? = nil) {
    let resized = pixels != self.pixels
    self.pixels = pixels
    ask.ask(shown: shown, zoom: zoomed ?? .zero, picture: pixels, settled: !zooming)
    let turning = Self.turned(from: self.window, to: window) || (turnTimer != nil && resized)
    if turning, !report.holds(.resizing) {
      turn()
    }
    // The first window the stage is laid out in is no change, and one the person resizes by hand is theirs.
    let moved = self.window != .zero && window != self.window && !report.holds(.resizing)
    if resized || moved {
      let now = elapsed()
      foldHold.laidOut(window: moved, at: now)
      holdForFold(at: now)
    }
    self.window = window
    let viewport = next()
    tell(reshaping ? endReshaping() : viewport)
  }

  /// The device's hinge, as the stage reads it while a visit is under way: a fold that changes holds the viewport
  /// until the fold has stayed as it is, and the stage's size too if it changed meanwhile (``FoldHold``), then tells
  /// the size it ended at, only if it changed.
  ///
  /// - Parameter fold: How the hinge is folded; nil once it is no longer followed.
  func folded(_ fold: FoldHold.Fold?) {
    let now = elapsed()
    foldHold.hinge(fold, at: now)
    holdForFold(at: now)
  }

  /// Whether the person is resizing the window by hand: nothing is told meanwhile, and the size it ends at once done.
  ///
  /// - Parameter resizing: Whether they are.
  func resizing(_ resizing: Bool) {
    if resizing {
      report.hold(.resizing)
    } else {
      tell(release(.resizing))
    }
  }

  /// Hides the picture, or shows it again. Hidden as the scene goes to the background, before the handler that said
  /// so returns, so the snapshot the system takes and keeps of the app never holds the Mac's screen. While the scene
  /// is only inactive, under Control Center, a notification or the app switcher, the picture stays as it was.
  ///
  /// - Parameter hidden: Whether the picture hides.
  func hide(_ hidden: Bool) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    metalLayer.isHidden = hidden
    CATransaction.commit()
    if hidden {
      CATransaction.flush()
    }
  }

  /// The scene went to the background, or came back from it. Away, nothing is told as the system lays the scene out
  /// at other sizes for it; back, the size the stage ends at is told, if it changed.
  ///
  /// - Parameter away: Whether the scene is away.
  func away(_ away: Bool) {
    if away {
      report.hold(.background)
    } else {
      tell(release(.background))
    }
  }

  private func showNote() {
    lines.noteShown = true
    noteTimer?.cancel()
    // The note holds a moment, then fades; control stopping or the visit ending cancels it.
    noteTimer = after(Motion.noteHold) { $0.hideNote() }
  }

  private func hideNote() {
    noteTimer?.cancel()
    noteTimer = nil
    if lines.noteShown {
      lines.noteShown = false
    }
    if tipWaits {
      tipWaits = false
      playGestureTip(after: Motion.noteGap)
    }
  }

  // The tip shows for as long as the control note does, once the note has faded, while the person controls the Mac.
  private func playGestureTip(after gap: Duration) {
    gestureTipTimer?.cancel()
    // The tip waits for the note to fade, holds, then goes; control stopping or the visit ending cancels it.
    gestureTipTimer = after(gap) { pane in
      guard pane.input.controlling else {
        return
      }
      pane.lines.gestureTip = true
      pane.tipPlayed?()
      pane.tipPlayed = nil
      pane.gestureTipTimer = pane.after(Motion.noteHold) { $0.lines.gestureTip = false }
    }
  }

  // The focus settled: the keyboard comes or goes, unless the stage stopped wanting the focus meanwhile.
  private func settleFocus(caret: Region?) {
    guard input.focusWanted else {
      return
    }
    let busy = input.typed.shows || input.hold.dictating
    switch input.fieldKeyboard.due(at: input.elapsed(), up: input.typing, busy: busy) {
    case .show:
      // The picture shows the whole display, so the caret's share of the display is its share of the picture.
      if !input.typing, let caret {
        let x = Pointer.share(caret.x) + Pointer.share(caret.width) / 2
        place = CGPoint(x: x, y: Pointer.share(caret.y) + Pointer.share(caret.height) / 2)
        restand()
      }
      input.typing = true
    case .hide:
      focusHides = true
      input.typing = false
    case nil:
      break
    }
  }

  // After `wait` on the pane's clock, `then` acts on the pane, unless the wait is cancelled first or the pane is gone.
  private func after(_ wait: Duration, then: @escaping @MainActor (StagePane) -> Void) -> Task<Void, Never> {
    // Unstructured: a wait that acts only while the pane stands; whoever keeps it cancels it as what it serves goes.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled, let self else {
        return
      }
      then(self)
    }
  }

  // Waits `wait` for a panning finger to rest: told once it has rested for ``Motion/fingerRest`` since it last moved,
  // and waiting on for the rest of that otherwise. The wait ends with the pane.
  private func waitForRest(_ wait: Duration) {
    restTimer = after(wait) { pane in
      let still = pane.elapsed() - pane.lastMove
      guard still >= Motion.fingerRest else {
        pane.waitForRest(Motion.fingerRest - still)
        return
      }
      pane.restTimer = nil
      pane.rested()
    }
  }

  // A stopwatch on `clock`, started now.
  private static func stopwatch<Kept: Clock<Duration>>(_ clock: Kept) -> () -> Duration {
    let start = clock.now
    return {
      start.duration(to: clock.now)
    }
  }

  private func hideGestureTip() {
    gestureTipTimer?.cancel()
    gestureTipTimer = nil
    tipPlayed = nil
    if lines.gestureTip {
      lines.gestureTip = false
    }
  }

  // How fingers point, once the person controls the Mac and the room is known: their pick for the Mac, else the way
  // they chose in Settings, else what the room said as control first started in the visit.
  private func settlePointing() {
    guard input.controlling, let room = room?.whole, room.width > 0, room.height > 0 else {
      return
    }
    pick(pointing.mode(room: room, picked: picked(), preferred: preferred()))
  }

  // How the card stands now, as the place, the room and the picture's frame in it are: how far it rises at Fit, clear
  // of a keyboard, and how much of the stage is covered then. Each is said only as it changes.
  private func restand() {
    var lift: CGFloat = 0
    var covered = (top: CGFloat.zero, bottom: room?.foot ?? .zero)
    if zoom == .fit, let room {
      let frame = PictureFit.frame(display: shape ?? .zero, in: room.fitting, top: true)
      let place = place.map { frame.minY + $0.y * frame.height }
      lift = KeyboardLift.lift(self.lift, place: place, cover: room.cover, top: frame.minY, bottom: frame.maxY)
      covered.top = max(.zero, lift - frame.minY)
      covered.bottom = room.cover.map { max(.zero, frame.maxY - lift - $0) } ?? .zero
    }
    if lift != self.lift {
      self.lift = lift
    }
    if covered != self.covered {
      self.covered = covered
    }
  }

  // The keys row came or went: the viewport is held, and let go once the room has stayed as it is. A wait under way
  // starts over, so only the room the row ends in is told.
  private func settle() {
    report.hold(.settling)
    settleTimer?.cancel()
    settleTimer = after(Motion.roomSettle) { pane in
      pane.tell(pane.endSettling())
    }
  }

  // Whether a window turned: from taller than wide to wider than tall, or back. A square or empty one is neither.
  private static func turned(from old: CGSize, to new: CGSize) -> Bool {
    (old.height > old.width && new.width > new.height) || (old.width > old.height && new.height > new.width)
  }

  // The device turned, or the stage was laid out at a new size as it turns: the viewport is held, and let go once the
  // stage has stayed at one size. A wait under way starts over.
  private func turn() {
    report.hold(.turning)
    turnTimer?.cancel()
    turnTimer = after(Motion.roomSettle) { pane in
      pane.turnTimer = nil
      pane.tell(pane.release(.turning))
    }
  }

  // Holds the viewport for a fold while its hold has time left, with one wait for its end.
  private func holdForFold(at now: Duration) {
    if foldTimer == nil, let left = foldHold.left(at: now) {
      report.hold(.folding)
      waitForFold(left)
    }
  }

  // Waits `wait` for a fold's hold to end, which a later fold or a new size may have moved on meanwhile: it waits on
  // for what is left of it then, and lets the viewport go once nothing is. The clock is read once for both, so no
  // hold is left with nothing waiting to end it.
  private func waitForFold(_ wait: Duration) {
    foldTimer = after(wait) { pane in
      if let left = pane.foldHold.left(at: pane.elapsed()) {
        pane.waitForFold(left)
      } else {
        pane.foldTimer = nil
        pane.tell(pane.release(.folding))
      }
    }
  }

  // The room has stayed as it is, or the visit it was for ended.
  private func endSettling() -> Viewport? {
    guard let settleTimer else {
      return nil
    }
    settleTimer.cancel()
    self.settleTimer = nil
    return release(.settling)
  }

  // The stage is laid out at the new shape, or the visit it was for ended.
  private func endReshaping() -> Viewport? {
    guard reshaping else {
      return nil
    }
    reshaping = false
    return release(.fitting)
  }

  // A visit begins, or begins again: it knows no display yet, and tells its size afresh.
  private func newVisit() {
    visits &+= 1
    report.newVisit()
    display = nil
  }

  // Lets go of `reason`: the viewport to tell once nothing holds it, if it changed or the picture was asked for.
  private func release(_ reason: ViewportHold) -> Viewport? {
    report.release(reason)
    return next()
  }

  // What is asked of the Mac on the display shown, unless told already or held.
  private func next() -> Viewport? {
    guard let display else {
      return nil
    }
    let pixels = ask.pixels
    return report.next(
      Viewport(display: display, width: UInt32(pixels.width), height: UInt32(pixels.height), region: ask.region)
    )
  }

  // Takes a zoom about a middle, telling the visit Fit or 100% where that changes what the window draws.
  func take(_ zoom: StageZoom, middle: CGPoint?) {
    self.middle = middle
    guard zoom != self.zoom else {
      return
    }
    let scale = self.zoom.scale
    self.zoom = zoom
    restand()
    if zoom.scale != scale {
      events.scale(zoom.scale)
    }
  }

  // Keeps the zoom for the display shown, or forgets it at Fit.
  private func keep() {
    guard let display = zoomDisplay else {
      return
    }
    keepZoom(display, zoomed.map { KeptZoom(zoom: $0, middle: middle ?? Self.centre) })
  }

  // Tells the visit a viewport, when there is one to tell, with a line in the log for each: every size told may start
  // the Mac's picture afresh, so a run on a device counts them.
  private func tell(_ viewport: Viewport?) {
    guard let viewport else {
      return
    }
    let part = viewport.region.map { " of a part \($0.width) × \($0.height) wide" } ?? ""
    Log.stage.notice(
      "Told the Mac a viewport: \(viewport.width) × \(viewport.height) on display \(viewport.display)\(part, privacy: .public)"
    )
    events.resized(viewport)
  }
}
