import CoreGraphics
import EchoFront
import EchoLink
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
  /// which display it shows, kept while a dropped or paused link is tried again, and nil once the visit ends, or, where
  /// its page slides away then, once that is gone.
  private(set) var shape: CGSize?
  /// How large the picture shows: Fit, or zoomed between Fit and the most. A new zoom starts the clicks' row over and
  /// disarms a tap's drag, as what is under a place on the glass changed.
  private(set) var zoom = PictureZoom.fit {
    didSet {
      if zoom != oldValue {
        input.pointer.startOver()
        input.padDrag.disarm()
      }
    }
  }
  /// Fit, or 100% for any zoom past Fit, as the window's controls name the two.
  var scale: ViewerScale {
    zoom.scale
  }
  /// The middle of what shows while zoomed, as shares of the display, kept as the picture scrolls; nil for the
  /// picture's top left.
  @ObservationIgnored private(set) var middle: CGPoint?
  /// Whether the page with the picture on it slides away as the visit is left: its last picture then stands as it did,
  /// at its zoom, until the page is gone or the next visit begins, never pulled over its room on the way.
  @ObservationIgnored var slidesAway = false {
    didSet {
      if !slidesAway, standsLeft {
        forgetPlace()
      }
    }
  }
  // Whether the picture of a visit that ended still stands as it did.
  @ObservationIgnored private var standsLeft = false
  /// The part of the display the pictures drawn now show, as the Mac said as their generation started; nil for all of
  /// it.
  @ObservationIgnored var region: Region?
  /// What the stage that shows the pane does for it, while one does.
  @ObservationIgnored var stage = ShowingStage()
  /// The size in pixels of the pictures drawn now, which the layer draws them at; nil until a generation started.
  @ObservationIgnored var pictures: CGSize?
  /// The picture last drawn on the layer, which a new generation stands a still of where it showed.
  @ObservationIgnored let drawn: DrawnPicture
  /// The small still of the picture last drawn, which the home's card shows of the open visit.
  @ObservationIgnored let still: LiveStill
  /// The still of it that the card shows while the pointer is under a round corner of the glass, in full screen.
  @ObservationIgnored let cornerStill: LiveStill
  // The wait for a panning finger to rest: one at a time, which waits on while the finger moved since it began.
  @ObservationIgnored var restTimer: Task<Void, Never>?
  /// The zoom to type, and what it comes back to.
  @ObservationIgnored var typingZoom = TypingZoom()
  /// Whether the picture zooms to type and keeps the caret in sight, as Settings' Zoom to Type says: turned off, a zoom
  /// to type that holds ends (``zoomToTypeOff()``).
  @ObservationIgnored var zoomsToType = true {
    didSet {
      if oldValue, !zoomsToType {
        zoomToTypeOff()
      }
    }
  }
  /// When the view follows the caret.
  @ObservationIgnored var caretFollow = CaretFollow()
  /// The caret, as shares of the display, as the Mac last told it; nil where the app won't say.
  @ObservationIgnored var caret: CGRect?
  /// Whether Echo's keyboard is up over the picture, or comes back by itself, as last seen, so each change is told
  /// once.
  @ObservationIgnored var keyboardUp = false
  /// How long Echo's keyboard last took to come or go, in seconds, as it told; nil before it has. The zoom to type
  /// moves on the spring it rises on (``Motion/typingSettle(keyboard:)``).
  @ObservationIgnored var keyboardTime: Double?
  /// When Echo's keyboard comes to rest from its last move, on the pane's clock.
  @ObservationIgnored var keyboardRests = Duration.zero
  /// Whether the person asked for the map back while Echo's keyboard is up; it goes again with the keyboard, the
  /// display or the visit.
  @ObservationIgnored var mapAsked = false
  /// Where Echo's keyboard floats over the window, in its coordinates; nil while it is docked or down.
  @ObservationIgnored var floating: CGRect?
  /// The waits for the Mac's pictures: for a display switched to to start, then for a generation's first picture and
  /// the ones that sharpen it.
  @ObservationIgnored private(set) lazy var waits = PictureWaits(
    drawn: drawn,
    clock: clock,
    first: Motion.firstPictureWait,
    sharper: Motion.sharpenWait,
    isHeld: { [weak self] in self?.report.isHeld ?? true },
    ask: { [weak self] in self?.askForPicture() },
    answered: { [weak self] in
      guard let self else {
        return
      }
      askTime.answered(at: elapsed())
    },
    lost: { [weak self] in self?.events.noPicture() }
  )
  // The display and the part of it each of the last few generations showed, newest last, so a still of a picture
  // stands where its own generation of its own session showed it, and only over its own display.
  @ObservationIgnored var parts = PictureParts()
  // When a panning finger last moved, as time since the pane was made on its clock.
  @ObservationIgnored var lastMove = Duration.zero
  // The time since the pane was made, on its clock.
  @ObservationIgnored let elapsed: () -> Duration
  /// The visit as its window draws it, while one is under way.
  private(set) var chrome: ViewerChromeState?
  /// What the stage says over the visit's picture now: the control note, the gesture tip in its place, and the line
  /// about how the scene last left while it plays at the picture's foot.
  var lines = StageLines()
  /// The tip about the keys (``KeyRowTip``), while it shows.
  var rowTip: KeyRowTip?
  /// The key first in view where the keys row's middle rests, kept for the visit; nil for its start.
  private(set) var middleStart: KeyRowKey?
  /// How the keys row last laid out at its width.
  private var rowMode: KeyRowMode?
  /// How far the picture's card rises at Fit, in points, clear of a keyboard; none with the keys row alone, which the
  /// picture's room ends above, and none at 100%, where the picture already fills its room.
  private(set) var lift: CGFloat = 0
  /// How much of the picture's view what stands over the picture's room covers: the bar at its top, a keyboard with the
  /// keys row on it at its foot. The view ends above the row at rest at every zoom, so only a keyboard that reaches it
  /// covers its foot; and at Fit, risen by the lift, the bar covers its top once it has risen under it.
  private(set) var covered: (top: CGFloat, bottom: CGFloat) = (0, 0)
  // Whether one of Echo's own sheets or lists is over the picture, and whether the system's share sheet is.
  private var overPicture = false
  private var sharingFiles = false
  private var pickerUp = false
  /// Where the picture stands on the stage at its zoom (``stands(at:)``), as the room is now; nil until the room and
  /// the display's shape are known. Told as it changes, so a room that moves the picture without covering more of it,
  /// as a keyboard coming over the trackpad's room past Fit, still lands a zoom under way where the picture now rests.
  private(set) var standing: CGRect?
  /// The share of the room beside a zoomed picture narrower than the stage that is before it, as at Fit
  /// (``PictureRoom/lead(display:)``). Told as it changes, as folding the device changes nothing else of a zoomed one.
  private(set) var lead = PictureRoom.centred
  /// The shown display's size in the Mac's points, which a finger's scroll is scaled to; nil until the Mac says.
  private(set) var points: CGSize?
  /// The Mac's pointer's shape, which Trackpad mode draws: handed to the stage as it changes, outside what the window
  /// observes, so a shape changing never draws the stage again.
  @ObservationIgnored private(set) var pointerShape = PointerShape.arrow
  /// Whether a zoom past Fit moves the picture now, by fingers or as it settles: the stage shows it in all its room
  /// then, ahead of the zoom the window lays out, so the window stands nothing in the room under it at Fit.
  private(set) var zoomMoves = false
  /// The layer the picture is drawn into.
  @ObservationIgnored let metalLayer = CAMetalLayer()
  /// The stills of pictures no longer drawn: the one before a new generation, and the last of the whole display.
  @ObservationIgnored let stills = StageStills()
  /// Where the person's keys, clicks and scrolls on the stage go.
  @ObservationIgnored let input: StageInput
  /// The pinch moving the picture, which the pad under it follows at each refresh, ahead of the zoom it settles at.
  @ObservationIgnored let livePinch = LivePinch()
  /// The finger sliding a side of full screen in or out, as it moves.
  @ObservationIgnored let pull = FullScreenPull()
  /// What a finger slid in from each side does in full screen, as the window says.
  @ObservationIgnored var swipes = FullScreenSwipes()
  /// Whether the picture stands in full screen where the pointer is on the Mac's screen, rather than moving only as
  /// the pointer nears an edge, as Settings › Full Screen says.
  @ObservationIgnored var standsAtPointer = false
  /// What the stage tells and asks whoever runs its visits, set once they attach.
  @ObservationIgnored var events = StageEvents.none {
    didSet { input.events = events }
  }
  @ObservationIgnored private let clock: any Clock<Duration>
  /// The time on the refreshes' clock, in seconds, as a display link's timestamps are: what a zoom's settle is timed
  /// on.
  @ObservationIgnored let refreshTime: () -> Double
  // What the Mac is told of the stage's size: its pixels on the display shown, once per size, nothing while held.
  @ObservationIgnored var report = ViewportReport()
  @ObservationIgnored var pixels = CGSize.zero
  @ObservationIgnored var display: UInt32?
  // Whether a new shape waits for the stage to lay out at it, so the size it ends at is the one told.
  @ObservationIgnored var reshaping = false
  // The wait before the control note fades.
  @ObservationIgnored var noteTimer: Task<Void, Never>?
  // The wait before the switch line is let go, once it has played.
  @ObservationIgnored var lineTimer: Task<Void, Never>?
  // The wait before the paste tip goes.
  @ObservationIgnored var rowTipTimer: Task<Void, Never>?
  // The picture's room and what stands at its foot, as the window last measured them.
  @ObservationIgnored var room: PictureRoom?
  // The wait for the picture's room to stay as it is, once the keys row came or went.
  @ObservationIgnored var settleTimer: Task<Void, Never>?
  // The window's size as the stage last laid out in it, which tells a turn.
  @ObservationIgnored var window = CGSize.zero
  // The wait for the stage to stay at one size, once the device turned.
  @ObservationIgnored var turnTimer: Task<Void, Never>?
  // When a fold of the device's hinge holds the viewport, and the wait for it to end.
  @ObservationIgnored var foldHold = FoldHold()
  @ObservationIgnored var foldTimer: Task<Void, Never>?
  // The wait for the Mac's focus to settle, which a newer focus or a new session cancels.
  @ObservationIgnored private var focusTimer: Task<Void, Never>?
  /// Where the person last worked on the picture, as a share of its width and height: where they last clicked, which
  /// the on-screen keyboard's marks stand by.
  @ObservationIgnored private(set) var place: CGPoint?
  // How fingers point on a Mac the person never picked a way for, worked out once a visit for each way up.
  @ObservationIgnored private var pointing = TouchModeDefault()
  // Whether the gesture tip waits for the control note to go, the wait before it goes itself, and what is told as it
  // shows.
  @ObservationIgnored var tipWaits = false
  @ObservationIgnored var gestureTipTimer: Task<Void, Never>?
  @ObservationIgnored var tipPlayed: (() -> Void)?
  // What is asked of the Mac for the picture.
  @ObservationIgnored var ask = RegionAsk()
  // The part the view wants while it moves and hasn't come to rest, which is asked only once it does, or where what
  // shows leaves what is drawn.
  @ObservationIgnored var moving = MoveAsk()
  // How long the Mac takes to answer what is asked of the display, measured as its first pictures draw.
  @ObservationIgnored var askTime = AskTime()
  // Whether the pinch under way asks ahead of the fingers' lift, and the wait after which it counts as paused.
  @ObservationIgnored var pinchAsk = PinchAsk()
  @ObservationIgnored var pinchPause: Task<Void, Never>?
  // Counts the visits begun and ended, so work that awaited across one's end drops what it was to do.
  @ObservationIgnored var visits = 0
  // The display the zoom is kept for, which outlasts a pause, when the visit forgets its display until the Mac says it
  // again.
  @ObservationIgnored var zoomDisplay: UInt32?
  // The window the picture goes to once its display comes on, as shares of it (``show(window:on:)``).
  @ObservationIgnored var windowWaits: (display: UInt32, window: CGRect)?
  // The middle of the display, where a zoom no place asks about goes.
  static let centre = CGPoint(x: 0.5, y: 0.5)

  /// Creates the pane, its layer set as the Mac's is.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What the control note, the switch line, the Mac's focus settling and key repeats are timed on.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  ///   - refreshTime: Reads the time on the refreshes' clock: the device's media time, unless a test gives its own.
  ///   - drawn: Where the picture last drawn is kept: one that tells the main actor at once, unless a test holds what
  ///     it tells.
  ///   - hapticPlayer: What plays what the person feels of the stage; nothing unless given.
  ///   - playsHaptics: Whether what the person feels of the stage plays now; never unless given.
  init(
    clipboard: MobileClipboard,
    choice: @escaping () -> KeyboardChoice,
    clock: any Clock<Duration>,
    hardwareKeyboard: Bool = false,
    refreshTime: @escaping () -> Double = { CACurrentMediaTime() },
    drawn: DrawnPicture = DrawnPicture(),
    hapticPlayer: HapticPlayer = .none,
    playsHaptics: @escaping () -> Bool = { false }
  ) {
    self.clock = clock
    self.refreshTime = refreshTime
    self.drawn = drawn
    still = LiveStill(of: drawn, clock: clock)
    cornerStill = LiveStill(of: drawn, clock: clock)
    elapsed = clock.elapsed()
    input = StageInput(
      clipboard: clipboard,
      choice: choice,
      clock: clock,
      hardwareKeyboard: hardwareKeyboard,
      hapticPlayer: hapticPlayer,
      playsHaptics: playsHaptics
    )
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
    pinchPause?.cancel()
  }

  /// The picture scrolled: what shows has its middle there now.
  ///
  /// - Parameter middle: The middle of what shows, as shares of the display.
  func scrolled(to middle: CGPoint) {
    self.middle = middle
  }

  /// The Mac's pointer is in this shape now.
  ///
  /// - Parameter shape: Its shape.
  func showPointer(_ shape: PointerShape) {
    guard shape != pointerShape else {
      return
    }
    pointerShape = shape
    stage.shapes(shape)
  }

  /// Fingers point as the person, or the room, picked on the visit's Mac.
  ///
  /// - Parameter mode: Touch or Trackpad.
  func pick(_ mode: TouchMode) {
    if input.touchMode != mode {
      input.touchMode = mode
      restand()
    }
  }

  /// The keys row's middle came to rest with `key` first in view, kept for the visit.
  ///
  /// - Parameter key: The key; nil for its start.
  func middleRests(at key: KeyRowKey?) {
    middleStart = key
  }

  /// The keys row laid out anew: where it changes between fitting and scrolling, or the left card joins the middle or
  /// leaves it, the middle goes back to its start.
  ///
  /// - Parameter mode: How it laid out.
  func rowLaidOut(_ mode: KeyRowMode) {
    if mode != rowMode {
      rowMode = mode
      middleStart = nil
    }
  }

  /// A visit begins, or carries on after a pause: it tells its size afresh once the Mac says which display it shows,
  /// and the stills of the session before stand only until the new session's first picture shows fully.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: VisitInput) {
    slidesAway = false
    self.input.begin(input)
    newVisit()
    stills.carryOn()
  }

  /// The visit ended: the zoom to type ends, the zoom is kept for the display shown, the picture has its whole room
  /// again, at Fit, the home's still of it goes, and nothing is told until a display of the next. While its page slides
  /// away the picture stands as it did until the page is gone (``slidesAway``).
  func end() {
    let stood = (zoom, middle)
    mapAsked = false
    endTypingZoom()
    caretFollow = CaretFollow()
    keep()
    zoomDisplay = nil
    windowWaits = nil
    chrome = nil
    input.end()
    hideNote()
    lineTimer?.cancel()
    lines.switchLine = nil
    hideRowTip()
    middleStart = nil
    _ = endReshaping()
    _ = endSettling()
    newVisit()
    waits.end()
    input.forgetDisplay()
    forgetPictures()
    ask.forget()
    moving = MoveAsk()
    tipWaits = false
    hideGestureTip()
    if slidesAway {
      // As it stood, a zoom to type too, though the zoom from before that is the one kept.
      (zoom, middle) = stood
      restand()
      standsLeft = true
    } else {
      forgetPlace()
    }
  }

  // Where the picture of a visit that ended stood goes: the next one starts at Fit in its whole room.
  private func forgetPlace() {
    standsLeft = false
    shape = nil
    zoom = .fit
    middle = nil
    region = nil
    pictures = nil
    stills.forget(over: metalLayer)
    place = nil
    points = nil
    pointing = TouchModeDefault()
    restand()
  }

  /// A new session began, which knows no size yet, whose pictures were told apart from the session before's as its gate
  /// stood, and whose first focus only says where things stand. A wait for a picture under way starts over with every
  /// try, so one that ran out against the session before never says no picture drew for this one.
  func newSession() {
    report.newSession()
    waits.startOver()
    input.forgetPlaces()
    focusTimer?.cancel()
    input.fieldKeyboard.startOver()
    input.focusStartsOver()
  }

  /// The Mac's focus as it is now, while the stage wants it: a zoomed view follows the caret while the person types,
  /// the input is for a password at once whenever the field the app names is one, whatever the keyboard, and focus
  /// newly placed keeps the waiting text from going by itself (``StageInput/fieldHeard(_:)``). While the
  /// on-screen keyboard follows the Mac's fields, it comes or goes once the focus settles, as ``FieldKeyboard`` says,
  /// by changing only the input's typing, and coming, it keeps the caret clear, as the place the person works. With a
  /// hardware keyboard it neither comes nor goes, and the focus is only where things stand.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    guard input.focusWanted else {
      return
    }
    if input.focusTurn.map({ $0 != focus.turn }) ?? false {
      input.clickAim.focusMoved()
    }
    // A caret is a place on the display the Mac posts to, which, while another is asked for, may not be the one shown.
    let caret = input.fence.awaits ? nil : focus.placedCaret
    if !input.fence.awaits {
      caretFollow.heard(caret, turn: focus.turn, at: input.elapsed())
      caretHeard(caret)
    }
    input.fieldHeard(focus)
    guard input.followsFields else {
      input.fieldKeyboard.stands(focus)
      return
    }
    guard let wait = input.fieldKeyboard.heard(focus, at: input.elapsed()) else {
      return
    }
    focusTimer?.cancel()
    focusTimer = after(wait) { $0.settleFocus(caret: caret) }
  }

  /// The Mac shows `display`, which gives the picture its shape. A shape new to the stage is laid out first, and the
  /// size the stage ends at is told then: the stage's last size would ask the Mac for a picture it doesn't fit. A
  /// display other than the one shown ends the zoom to type, keeps the zoom of the one before, and opens at its own
  /// kept zoom, else at Fit, about its kept middle even at the same size; the home's still of the one before goes,
  /// with every still the stage stands of it. What moved the view, the waits for the Mac's focus and for a
  /// generation's pictures, and the caret of the display before all stop. Switched from a display shown, the layer
  /// hides until the new display's first picture is drawn, and what lands at a place waits until then
  /// (``DisplayFence``), asking the Mac again while it starts none (``PictureWaits``). A new size of the display
  /// shown lets go of the stills of its old size, which would stretch over the new, and hides the layer, and what lands
  /// at a place waits, until a new picture of the generation placed is drawn, not the one before drawn again, which
  /// the Mac is asked for afresh: the stage may ask the same size of it, which it would otherwise never tell again, and
  /// the Mac may go on with the same generation.
  func show(display: DisplayInfo) {
    let other = display.id != zoomDisplay
    let pixels = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if other {
      mapAsked = false
      input.forgetPlaces()
      endTypingZoom()
      caretFollow = CaretFollow()
      keep()
      ask.forget()
      moving = MoveAsk()
      region = nil
      let switches = zoomDisplay != nil
      zoomDisplay = display.id
      forgetPictures()
      stopWaits()
      // Switched from a display shown, the layer holds its picture, and the Mac may still post there.
      if switches {
        stills.blank(over: metalLayer)
        input.displaySwitched()
        input.awaitDisplay()
        waits.awaitStart()
      } else {
        stills.forget(over: metalLayer)
      }
    } else if let shape, pixels != shape {
      let now = drawn.now()
      let placed = parts.last?.generation ?? now.tag?.generation ?? now.awaited
      // Every frame of it drawn so far, even through a size before, is of a size gone.
      let stale = placed.flatMap(drawn.lastFrame(of:))
      forgetPictures()
      stills.blank(over: metalLayer)
      input.awaitDisplay()
      input.forgetPlaces()
      if let placed {
        // The Mac may go on with the same generation, which the home's still is made of again.
        still.shows(placed)
        cornerStill.shows(placed)
        awaitPictures(of: placed, after: stale)
      } else {
        waits.supersede()
      }
      report.ask()
    }
    let filled = restsFilling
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
      settlePointing()
    }
    self.display = display.id
    if other {
      let kept = opening(display.id)
      let zoom = kept.map { kept in fit.map { PictureZoom(kept.zoom, fit: $0) } ?? .zoomed(kept.zoom) }
      let stood = self.zoom
      take(zoom ?? .fit, middle: kept?.middle)
      // Said also where nothing moved: a visit opened again after it ended remembers the zoom it ended at.
      if self.zoom == stood {
        events.zoomed(zoomStanding)
      }
      // The part shown on the new display is known only once the stage lays out there, so only that is asked for.
      if stage.switched(), !reshaping {
        reshaping = true
        report.hold(.fitting)
      }
    } else if filled {
      take(.fit, middle: middle)
    }
    tell(next())
  }

  // Every picture of the display before goes: the parts its generations showed, the picture last drawn and the
  // home's still of it.
  private func forgetPictures() {
    parts.forget()
    drawn.forget()
    still.forget()
    cornerStill.forget()
  }

  // What was under way for the display before stops: the wait for its focus to settle, for its pictures to sharpen
  // and for a finger to rest, and its caret goes.
  private func stopWaits() {
    waits.end()
    focusTimer?.cancel()
    restTimer?.cancel()
    restTimer = nil
    caret = nil
    input.fieldKeyboard.startOver()
  }

  /// The window measured the picture's room and what stands at its foot. As the keys row or a fold comes or goes the
  /// picture fits its room afresh, gliding there: nothing is told meanwhile, and the size the stage ends at is told
  /// once the room has stayed as it is for ``Motion/roomSettle``, so a row that comes and goes again at once tells
  /// nothing. As the picture comes to fill the room, or no longer does, a zoom that only fitted or filled it does the
  /// same in the new one, about the same middle; one past it stays, where it still covers the room.
  ///
  /// - Parameter room: The room, in points.
  func room(_ room: PictureRoom) {
    guard room != self.room else {
      return
    }
    let was = self.room
    let rowMoved = was.map { $0.rowTaken != room.rowTaken || $0.halves?.screen != room.halves?.screen } ?? false
    let filled = restsFilling
    if was.map({ $0.fills != room.fills }) == true {
      stage.fills(room.fills)
    }
    self.room = room
    if rowMoved || was.map({ $0.fills != room.fills }) == true {
      settle()
    }
    if filled || room.fills {
      take(filled ? .fit : zoom, middle: middle ?? worksAt)
    } else if case .zoomed(let value) = zoom, let fit, value <= fit {
      // A zoom at or under the room's Fit, as after a turn, is Fit.
      take(.fit, middle: nil)
    }
    restand()
    settlePointing()
  }

  // Where the person is on the display as the picture comes to fill the room: at Trackpad mode's pointer while they
  // control, else where they last clicked, if they did.
  private var worksAt: CGPoint? {
    input.controlling && input.touchMode == .trackpad ? input.pointerPoint(in: Self.unit) : place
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

  /// A zoom past Fit begins to move the picture, or its move ends.
  ///
  /// - Parameter moves: Whether one moves it now.
  func zoom(moves: Bool) {
    if moves != zoomMoves {
      zoomMoves = moves
    }
  }

  /// The visit as its window draws it now, which routes its input. A note about control goes as control stops.
  ///
  /// - Parameter chrome: Its chrome.
  func draw(_ chrome: ViewerChromeState) {
    if chrome != self.chrome {
      self.chrome = chrome
    }
    input.draw(chrome)
    settlePointing()
    restand()
    if !ControlNoteRule.shows(chrome) {
      tipWaits = false
      hideNote()
      hideGestureTip()
    }
  }

  /// Whether something is over the picture, so nothing goes to the Mac meanwhile.
  ///
  /// - Parameter covered: Whether it is.
  func cover(_ covered: Bool) {
    overPicture = covered
    holdInput()
  }

  /// Whether the system's share sheet is up over the stage, which covers the picture as Echo's own sheets do, apart
  /// from them: one shut while the sheet is up still leaves the picture covered.
  ///
  /// - Parameter up: Whether it is.
  func sharing(_ up: Bool) {
    sharingFiles = up
    holdInput()
  }

  /// Whether a system picker a palette row opened is up over the stage: no key, shortcut or menu item goes to the Mac
  /// until it is gone, apart from what covers the picture, so files may still be dropped on it.
  ///
  /// - Parameter up: Whether it is.
  func picker(_ up: Bool) {
    pickerUp = up
    holdInput()
  }

  // Nothing goes to the Mac while anything is over the picture or the stage.
  private func holdInput() {
    input.cover(overPicture || sharingFiles || pickerUp)
  }

  // The focus settled: the keyboard comes or goes, unless it stopped following the Mac's fields meanwhile.
  private func settleFocus(caret: Region?) {
    guard input.followsFields else {
      return
    }
    let busy = input.typed.drafts || input.listens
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
      keyboardWent(byPerson: false)
      input.typing = false
    case nil:
      break
    }
  }

  // After `wait` on the pane's clock, `then` acts on the pane, unless the wait is cancelled first or the pane is gone.
  func after(_ wait: Duration, then: @escaping @MainActor (StagePane) -> Void) -> Task<Void, Never> {
    clock.after(wait, on: self, then: then)
  }

  /// How fingers point, once the room is known, watching or controlling, so the room the way to point lays out stands
  /// the same either way: their pick for the Mac, else the way they chose in Settings, else what the room said as it
  /// was first known in the visit that way up.
  func settlePointing() {
    if let mode = way(picked: events.picked()) {
      pick(mode)
    }
  }

  /// How fingers point on the visit's Mac with no pick for it, as Settings gives; nil until the room is known.
  var unpicked: TouchMode? {
    way(picked: nil)
  }

  // How fingers point with this pick for the Mac, once the room is known.
  private func way(picked: TouchMode?) -> TouchMode? {
    guard let room, room.whole.width > 0, room.whole.height > 0 else {
      return nil
    }
    return pointing.mode(room: room, display: shape, picked: picked, preferred: events.preferred())
  }

  // How the card stands now, as the place, the room and the picture's frame in it are: how far it rises at Fit, clear
  // of a keyboard, how much of the stage is covered then, and where the picture stands. Each is said only as it
  // changes.
  func restand() {
    var lift: CGFloat = 0
    let stands = stands(at: zoom)
    var covered = (top: CGFloat.zero, bottom: stands.map { $0.frame.height - $0.shown.height } ?? .zero)
    if zoom == .fit, let room {
      let frame = room.fitted(display: shape ?? .zero)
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
    let lead = room?.lead(display: shape ?? .zero) ?? PictureRoom.centred
    if lead != self.lead {
      self.lead = lead
    }
    let standing = stands?.frame
    if standing != self.standing {
      self.standing = standing
    }
  }

  // A visit begins, or begins again: it knows no display yet, and tells its size afresh. A resizing by hand whose end
  // was never said holds it no longer.
  private func newVisit() {
    visits &+= 1
    report.release(.resizing)
    report.newVisit()
    display = nil
  }

  // Takes a zoom about a middle, as the room lets it stand, telling the visit where it stands where that changes.
  func take(_ asked: PictureZoom, middle: CGPoint?) {
    let zoom = allowed(asked)
    self.middle = middle
    guard zoom != self.zoom else {
      return
    }
    self.zoom = zoom
    restand()
    events.zoomed(zoomStanding)
  }
}
