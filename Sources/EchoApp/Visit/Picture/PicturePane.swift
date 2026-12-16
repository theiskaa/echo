import AppKit
import EchoFront
import EchoHost
import EchoUI
import EchoViewer
import EchoWire
import SwiftUI

/// The other Mac's picture and what sits on it, shown on the main window's card: the picture in its scroll view, at
/// Fit in the display's shape or zoomed past it up to twice the other Mac's size, its corners rounded in a window; the
/// solid overlay, the transfer card, and while zoomed the map and the zoom hint over it. One pane lives as long as the
/// app and serves each visit in turn; between visits it is hidden, and while one shows, the window it is in is left
/// out of the picture this Mac shares.
final class PicturePane: NSView {
  let picture: PictureView
  let scroller = NSScrollView()
  // Made with the first visit's chrome, as it has nothing to draw before.
  private var overlay: PassThroughHostingView<ViewerOverlay>?
  private let card = CornerCardView()
  private let speaker = SoundButtonView()
  /// The map of the display in the corner while zoomed.
  let map: PaneZoomMap
  /// The zoom hint at the top while the zoom changes.
  let hint = PaneZoomHint()
  /// The stills that stand for pictures no longer drawn while zoomed.
  let stills = PictureStills()
  /// The picture last drawn, kept for the still that stands while a new part of the display is on its way.
  let lastDrawn = DrawnPicture()
  /// The picture's zoom, and what the other Mac is asked for of it.
  var zooms = PaneZooming()
  /// The refreshes a settling zoom steps on, while one settles.
  var settleLink: CADisplayLink?
  /// The wait for the zoom hint to go.
  var hintTimer: Task<Void, Never>?
  /// The wait for a new generation's pictures to take the place of the still that stands for the one before.
  var swapTimer: Task<Void, Never>?
  /// Whether the scroll view is being scrolled by the person's hand, so what is asked of the other Mac waits for it to
  /// rest.
  var scrollsLive = false
  /// Whether the window is left out of the picture this Mac shares for the visit shown, so the picture may show.
  var leftOutDone = false
  /// The zoom kept for one of the shown Mac's displays, by its number; nil for none.
  var keptZoom: (UInt32) -> KeptZoom? = { _ in nil }
  /// Keeps the zoom for one of the shown Mac's displays, by its number, or forgets it at Fit.
  var keepZoom: (UInt32, KeptZoom?) -> Void = { _, _ in }
  /// What the pane's waits are timed on.
  let clock: any Clock<Duration>
  /// Whether the person asked for less motion, so the picture moves at once.
  let reduceMotion: () -> Bool
  private let leftOut: LeftOutWindow
  let input: PaneInput
  let events: PaneEvents
  private let host: PaneWindow
  private var report = ViewportReport()
  private(set) var chrome: ViewerChromeState?
  private var covered = false
  // Whether the stage takes the screen: the picture on black, its corners square.
  private var takesScreen = false
  /// Fit, or 100% for any zoom past Fit.
  var scale: ViewerScale {
    zooms.zoom.scale
  }
  // What was drawn last, so an update that changes nothing draws nothing.
  private var drawn: (chrome: ViewerChromeState, note: Bool, corner: CGFloat, drop: CGFloat)?
  /// How far the stats stand lower than their own place, clear of the map.
  private(set) var statsDrop: CGFloat = .zero
  // The control note, which holds a moment and fades: the pane then draws again without it.
  private lazy var note = PaneNote(hold: noteHold) { [weak self] in
    guard let self, let chrome else {
      return
    }
    apply(chrome)
  }
  private let noteHold: Hold
  /// Typing into the other Mac: the caret kept in sight at 100%, and Zoom to Type.
  var typing = PaneTyping()
  /// What moves the picture at 100% to keep the caret in sight.
  private(set) lazy var caretScroll = CaretScroll(scroller, reduceMotion: reduceMotion)
  /// Whether the pane wants the other Mac's focus, as the visit was last told.
  var focusTold = false
  /// Whether the pane itself is changing Fit or 100%, as a zoom to type comes or goes, so it isn't the person's choice.
  var choosingScale = false
  /// Time on the pane's clock, which typing is timed by.
  let elapsed: () -> Duration
  /// Tells the visit whether the other Mac's focus is wanted, set once a visit runs here.
  var focusWanted: (Bool) -> Void = { _ in }
  /// Whether input that lands at a place goes to the other Mac now: false while another display is on its way, whose
  /// caret may still be of the one before; set once a visit runs here.
  var placesInput: () -> Bool = { true }
  /// Whether the other Mac started the picture of the display asked for, drawn or not, so the focus it tells from now
  /// is of that display; set once a visit runs here.
  var startedAsked: () -> Bool = { true }
  /// The newest focus heard while another display was on its way, once the other Mac started it: heard as its first
  /// picture draws.
  var heldFocus: Focus?
  /// Whether a zoom to type given back waits to come back to Fit, as the visit refused it while it reconnects.
  var fitWaits = false
  /// Counts each choice of Fit or 100%, each display and each visit, so a change of scale asked for on a later turn
  /// never lands after one of them.
  var scaleTurn = 0
  /// The return to Fit asked for on the next turn, while it waits.
  var fitting: Task<Void, Never>?
  // The size of what shows of the picture and of the picture itself, as last laid out: a change moves what follows
  // the caret afresh.
  private var laidOut: (shown: CGSize, picture: CGSize)?
  /// Whether Zoom to Type is on, as Settings says: turned off, a zoom to type that holds comes back to Fit.
  var zoomsToType = false {
    didSet {
      guard zoomsToType != oldValue else {
        return
      }
      if !zoomsToType, typing.zoomToTypeOff() == .fit {
        fitWaits = true
        comeBackToFit()
      }
      tellFocus()
    }
  }

  /// The display shown, once known, until the visit ends.
  private(set) var display: DisplayInfo?

  /// The display shown while its picture is at Fit, the window's shape then being the display's.
  var displayAtFit: DisplayInfo? {
    laysOutFit ? display : nil
  }

  /// Whether the picture is laid out at Fit, as no pinch or settle has taken it past.
  var laysOutFit: Bool {
    zooms.laidOut == nil
  }

  /// Whether the person's input goes to the other Mac now.
  var isControlling: Bool {
    input.controlling
  }

  /// The other Mac's pointer's shape, as it last said, which this Mac's pointer takes over the picture while
  /// controlling: the arrow between visits.
  var pointerShape: PointerShape {
    get { picture.pointerShape }
    set { picture.pointerShape = newValue }
  }

  /// How a held key repeats: the other Mac's own, as it said.
  var keyRepeat: KeyRepeatPace {
    get { input.pace }
    set { input.pace = newValue }
  }

  /// The layer the picture is drawn into.
  var metalLayer: CAMetalLayer {
    picture.metalLayer
  }

  /// Creates the pane, hidden.
  ///
  /// - Parameters:
  ///   - preferences: Whether system shortcuts go to the other Mac.
  ///   - leftOut: Where the window showing a visit is left out of the picture this Mac shares.
  ///   - events: Whoever runs the visits shown here.
  ///   - window: The window the pane is in, once it is made.
  ///   - noteHold: Waits out the time the control note holds.
  ///   - clock: What typing is timed on; the real clock unless a test says otherwise.
  ///   - reduceMotion: Whether the person asked for less motion; the system's setting unless a test says otherwise.
  ///   - increaseContrast: Whether the person asked for more contrast; the system's setting unless a test says
  ///     otherwise.
  ///   - catchesKeys: Whether this Mac lets Echo catch keys before macOS acts on them: while Accessibility is on,
  ///     unless a test says otherwise.
  init(
    preferences: Preferences,
    leftOut: HiddenWindows,
    events: PaneEvents,
    window: PaneWindow,
    noteHold: Hold = Hold(),
    clock: any Clock<Duration> = ContinuousClock(),
    reduceMotion: @escaping () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion },
    increaseContrast: @escaping () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast },
    catchesKeys: @escaping () -> Bool = { AXIsProcessTrusted() }
  ) {
    self.leftOut = LeftOutWindow(leftOut)
    self.events = events
    host = window
    self.noteHold = noteHold
    elapsed = clock.elapsed()
    self.clock = clock
    self.reduceMotion = reduceMotion
    map = PaneZoomMap(increaseContrast: increaseContrast)
    let picture = PictureView(events: events, shortcut: { preferences.controlShortcut }, window: window.window)
    self.picture = picture
    input = PaneInput(
      picture: picture,
      preferences: preferences,
      window: window.window,
      onToggle: { events.event(.toggleControl) },
      controlChanged: window.controlChanged,
      catchesKeys: catchesKeys
    )
    super.init(frame: .zero)
    scroller.contentView = CenteringClipView()
    scroller.documentView = picture
    scroller.hasHorizontalScroller = true
    scroller.hasVerticalScroller = true
    scroller.autohidesScrollers = true
    scroller.wantsLayer = true
    // The pane does its own geometry: a title bar over it never insets the picture, nor moves it under the pointer.
    scroller.automaticallyAdjustsContentInsets = false
    addSubview(scroller)
    addSubview(map)
    addSubview(hint)
    addSubview(card)
    addSubview(speaker)
    isHidden = true
    if let canvas = picture.layer {
      stills.lie(in: canvas)
    }
    followTyping()
    followZoom()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  /// Where the picture's card stands in `view`, while one shows there.
  ///
  /// - Parameter view: A view the pane is in.
  /// - Returns: The card's frame in it, or nil while no card shows.
  func cardFrame(in view: NSView) -> CGRect? {
    guard card.isShown, !isHiddenOrHasHiddenAncestor, isDescendant(of: view) else { return nil }
    return convert(card.cardFrame, to: view)
  }

  /// A visit begins here: the window is left out of the picture this Mac shares before the pane shows, its picture
  /// hidden until every picture running here has left the window out, everything of the last visit is forgotten, and
  /// input goes through `input`. Whoever starts a visit calls this once.
  ///
  /// - Parameter input: Where the visit's input goes.
  func begin(_ input: VisitInput) {
    picture.metalLayer.opacity = 0
    leftOutDone = false
    leaveOut()
    report.newVisit()
    display = nil
    chrome = nil
    covered = false
    zoomStartsOver()
    picture.isScrolling = false
    picture.pointerShape = .arrow
    drawn = nil
    note.newVisit()
    card.show(nil, primary: {}, cancel: {})
    speaker.show(nil) { _ in }
    typingStartsOver()
    self.input.begin(input)
    isHidden = false
    needsLayout = true
  }

  /// The visit here ended: input stops, the pane hides, and only once the screen shows it hidden is the window back in
  /// the picture this Mac shares (``LeftOutWindow``). Its last picture stays in the layer, hidden: the next visit's
  /// picture shows only once it has drawn its own (``ViewerPresenter``). The layer's contents are never set here, as a
  /// Metal layer whose contents were set by hand shows no drawable presented to it after.
  func end() {
    input.end()
    picture.pointerShape = .arrow
    stopZooming()
    if typingDisplayChanged() {
      zooms.zoom = .fit
      zooms.laidOut = nil
    }
    chrome = nil
    typingStartsOver()
    note.pictureGone()
    display = nil
    isHidden = true
    CATransaction.flush()
    host.cardMoved()
    host.ended()
    leftOut.putBack()
  }

  // A visit begun before the window was made is left out as the pane gets one.
  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    if !isHidden, !leftOutDone {
      leaveOut()
    }
  }

  // The window is left out of the picture this Mac shares, and the picture shows once every picture running has,
  // unless the stills stand over it waiting for its first picture.
  private func leaveOut() {
    leftOut.leaveOut(host.window()) { [weak self] in
      guard let self else {
        return
      }
      leftOutDone = true
      if !stills.hidesLayer {
        picture.metalLayer.opacity = 1
      }
    }
  }

  /// Routes input again, as the window became key or stopped being key.
  func route() {
    input.route()
  }

  /// Whether the sidebar or the switch prompt is over the picture, or the window is changing Space: nothing goes to the
  /// other Mac meanwhile.
  ///
  /// - Parameter covered: Whether something is over the picture.
  func cover(_ covered: Bool) {
    guard covered != self.covered else {
      return
    }
    self.covered = covered
    if let chrome {
      input.route(chrome, covered: covered)
    }
  }

  /// Whether the stage takes the screen, where the picture stands on black with square corners, at Fit and at 100%.
  ///
  /// - Parameter takes: Whether it does.
  func takeScreen(_ takes: Bool) {
    guard takes != takesScreen else {
      return
    }
    takesScreen = takes
    needsLayout = true
    if let chrome {
      apply(chrome)
    }
  }

  /// Takes the display shown: the picture's shape, for input, Fit and the viewport, which is reported if it changed.
  func show(display: DisplayInfo) {
    let other = self.display?.id != display.id
    if let shown = self.display, shown.id != display.id {
      otherDisplay()
      if typingDisplayChanged() {
        zooms.zoom = .fit
        zooms.laidOut = nil
        picture.isScrolling = false
      }
    }
    let reshaped = self.display?.pixelWidth != display.pixelWidth || self.display?.pixelHeight != display.pixelHeight
    self.display = display
    picture.shape = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if other {
      takeKeptZoom(of: display)
    } else if reshaped, !laysOutFit {
      relayZoom()
    } else if reshaped {
      host.reshaped(display)
    }
    relayOut()
    tellZoom()
  }

  /// Fit, or one of the other Mac's pixels per pixel here, with the picture scrolling and opening at its top left,
  /// where its menu bar is; the viewport is reported if it changed.
  func show(scale: ViewerScale) {
    let target: StageZoom = scale == .fit ? .fit : .zoomed(1)
    if scale != self.scale, !choosingScale {
      typing.chose(scale, sizes: typingSizes)
      fitWaits = false
      scaleTurn &+= 1
    }
    caretScroll.stop()
    stopZooming()
    let from = zooms.zoom
    if scale == .fit {
      zooms.zoom = .fit
      zooms.laidOut = nil
    } else if from == .fit {
      // From Fit, 100% opens at the picture's top left, where the other Mac's menu bar is.
      lay(at: 1, topLeft: .zero)
    } else if from != target, let fit = fitValue {
      lay(at: 1, middle: shownPart?.middle ?? PaneZooming.centre, fit: fit)
    }
    picture.isScrolling = !laysOutFit
    relayOut()
    tellFocus()
    if from != zooms.zoom {
      zoomMoved(by: choosingScale ? .typing : .hand)
    }
    tellZoom()
    if !choosingScale {
      keepShownZoom()
    }
  }

  /// Whether a key that went to the other Mac is still down there, so the menu named for it sends no command.
  var holdsKeys: Bool {
    input.holdsKeys
  }

  /// One of the Mac's commands, from the menu named for it: sent once with its own keys alone, while control reaches
  /// the other Mac.
  ///
  /// - Parameter command: The command.
  func run(_ command: MacCommand) {
    let chord = MacCommandKeys.chord(command)
    input.send(letter: chord.letter, code: KeyCode.tab, modifiers: chord.modifiers)
  }

  /// Opens the other Mac's Spotlight, as ⌘Space does there, from the menu named for it, while control reaches it.
  func spotlight() {
    input.send(letter: nil, code: KeyCode.space, modifiers: .command)
  }

  /// The shared Mac offered what its drag carries, as the press left the picture: a drag of it begins here, if the
  /// press is still out of the picture.
  ///
  /// - Parameters:
  ///   - offered: The drag offered.
  ///   - start: Starts the fetch once a place on this Mac takes the drop.
  func drag(_ offered: DragOffered, start: @escaping @Sendable (DragDelivery) -> Void) {
    picture.drag(offered, start: start)
  }

  /// The visit is being left: a drag out of the picture ends there now, before everything is let go.
  func endDrag() {
    picture.endDrag()
  }

  /// A new session knows no size yet: the next report sends the size, whatever it is.
  func newSession() {
    report.newSession()
    lastDrawn.newSession()
    stills.carryOn()
  }

  /// Asks the other Mac for the picture again at the size it shows now, which starts it afresh there; during a resize,
  /// once it ends, at the size it went to.
  func askForPicture() {
    report.ask()
    reportViewport()
  }

  /// Draws the overlay and the card, and routes input for the chrome's mode. The control note shows the first time
  /// control begins in a visit, and each time while the picture has the screen.
  ///
  /// - Parameter chrome: What to draw.
  func apply(_ chrome: ViewerChromeState) {
    let wasChosen = self.chrome?.chosen == .controlling
    self.chrome = chrome
    controlMoved(from: wasChosen)
    let note = note.shows(over: chrome, hasScreen: takesScreen)
    input.route(chrome, covered: covered)
    tellFocus()
    comeBackToFit()
    fenceMayHaveOpened()
    if let drawn, drawn.chrome == chrome, drawn.note == note, drawn.corner == corner, drawn.drop == statsDrop {
      return
    }
    drawn = (chrome, note, corner, statsDrop)
    card.show(chrome.transfer) { [weak self] in
      self?.events.event(chrome.transferAction)
    } cancel: { [weak self] in
      self?.events.event(.cancelTransfer)
    }
    host.cardMoved()
    speaker.show(chrome.sound) { [weak self] wanted in
      self?.events.event(.wantSound(wanted))
    }
    if chrome.transfer != nil {
      needsLayout = true
    }
    showOverlay(ViewerOverlay(state: chrome, showsControlNote: note, corner: corner, headInset: statsDrop))
  }

  override func layout() {
    super.layout()
    scroller.frame = bounds
    let area = laysOutFit ? PictureFit.frame(display: picture.shape, in: scroller.contentSize) : bounds
    if laysOutFit {
      // The clip view centres a picture smaller than it.
      picture.frame = NSRect(origin: .zero, size: area.size)
    }
    overlay?.frame = area
    speaker.place(in: area)
    placeCard(in: area)
    roundCorners()
    placeStills()
    zoomRoomChanged()
    if !inLiveResize {
      reportViewport()
    }
    let room = (shown: scroller.contentSize, picture: picture.frame.size)
    if let laidOut, laidOut != room {
      self.laidOut = room
      roomChanged()
    } else {
      laidOut = room
    }
  }

  override func viewWillStartLiveResize() {
    super.viewWillStartLiveResize()
    holdReports(.resizing)
  }

  override func viewDidEndLiveResize() {
    super.viewDidEndLiveResize()
    releaseReports(.resizing)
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
    let points = PictureFit.frame(display: picture.shape, in: room).size
    let pixels = convertToBacking(NSRect(origin: .zero, size: points)).size
    let viewport = Viewport(display: display.id, width: UInt32(pixels.width), height: UInt32(pixels.height))
    if let told = report.ahead(viewport) {
      events.resized(told)
    }
  }

  // Zoomed, the picture is sized again when the new screen's scale differs, keeping the middle of what shows.
  override func viewDidChangeBackingProperties() {
    super.viewDidChangeBackingProperties()
    if !laysOutFit {
      let before = picture.frame.size
      relayZoom()
      if before != picture.frame.size {
        laidOut = (scroller.contentSize, picture.frame.size)
        roomChanged()
      }
    }
    reportViewport()
  }

  private func showOverlay(_ view: ViewerOverlay) {
    if let overlay {
      overlay.rootView = view
      return
    }
    let made = PassThroughHostingView(rootView: view)
    made.sizingOptions = []
    made.safeAreaRegions = []
    addSubview(made, positioned: .below, relativeTo: card)
    overlay = made
    needsLayout = true
  }

  func relayOut() {
    needsLayout = true
    layoutSubtreeIfNeeded()
    reportViewport()
  }

  // The picture's size at 100%: one of the other Mac's pixels per pixel here.
  var actualSize: NSSize? {
    guard let display else {
      return nil
    }
    return convertFromBacking(NSSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight)))
  }

  // The picture's corner: rounded on the card, square while the stage takes the screen.
  var corner: CGFloat {
    takesScreen ? .zero : MainLayout.screenRadius
  }

  // At Fit, and while a zoom leaves it no larger than what shows, the picture is rounded itself, on the card's ground;
  // larger, the scroll view it moves in is, on black. While the stage takes the screen, both stand on black.
  func roundCorners() {
    let room = zoomRoom
    let size = picture.frame.size
    let fits = laysOutFit || (size.width <= room.width && size.height <= room.height)
    picture.layer?.cornerRadius = fits ? corner : .zero
    picture.layer?.masksToBounds = fits
    scroller.layer?.cornerRadius = fits ? .zero : corner
    scroller.layer?.masksToBounds = !fits
    scroller.drawsBackground = takesScreen || !fits
    scroller.backgroundColor = .black
  }

  // The card's corner of the picture, at every layout: a transfer coming or changing lays the pane out again.
  private func placeCard(in area: NSRect) {
    card.place(in: area)
    host.cardMoved()
  }

  /// Tells the other Mac the picture's viewport, if it is to be told now: at Fit all of the display at the picture's
  /// pixels; zoomed and at rest, the part that shows with a margin, or all of it, as ``RegionAsk`` says, at this Mac's
  /// pixels but never more than the display's own; nothing while a pinch or a settle moves it.
  func reportViewport() {
    guard let display else {
      return
    }
    let viewport: Viewport
    if laysOutFit {
      let pixels = picture.pixels
      zooms.ask.ask(shown: nil, zoom: .zero, picture: pixels)
      viewport = Viewport(display: display.id, width: UInt32(pixels.width), height: UInt32(pixels.height))
    } else {
      guard zooms.phase.isIdle, let value = zooms.laidOut else {
        return
      }
      zooms.ask.ask(shown: shownPart?.rect, zoom: value, picture: wholePixels)
      let pixels = zooms.ask.pixels
      viewport = Viewport(
        display: display.id,
        width: UInt32(pixels.width),
        height: UInt32(pixels.height),
        region: zooms.ask.region
      )
    }
    tell(viewport)
  }

  /// Tells the other Mac `viewport`, if it is to be told now.
  ///
  /// - Parameter viewport: The viewport.
  func tell(_ viewport: Viewport) {
    if let told = report.next(viewport) {
      events.resized(told)
    }
  }

  /// Moves the stats down below the map while it shows, or back up as it goes.
  ///
  /// - Parameter mapShows: Whether the map shows.
  func dropStats(_ mapShows: Bool) {
    let drop = mapShows ? ViewerLayout.statsUnderMap : .zero
    guard drop != statsDrop else {
      return
    }
    statsDrop = drop
    if let chrome {
      apply(chrome)
    }
  }
}
