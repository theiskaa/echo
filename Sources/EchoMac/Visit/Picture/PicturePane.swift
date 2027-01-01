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
  let scroller = PictureScrollView()
  // Made with the first visit's chrome, as it has nothing to draw before.
  private var overlay: PassThroughHostingView<ViewerOverlay>?
  private let card = CornerCardView()
  private let speaker = SoundButtonView()
  /// The map of the display in the corner while zoomed.
  let map = PaneZoomMap()
  /// The zoom hint at the top while the zoom changes.
  let hint = PaneZoomHint()
  /// The generations of the picture: where the layer stands, the stills over it, and the waits for their pictures.
  let placing: PicturePlacing
  /// The picture's zoom, and what the other Mac is asked for of it.
  var zooms = PaneZooming()
  /// The refreshes a settling zoom steps on, while one settles.
  var settleLink: CADisplayLink?
  /// Whether the picture is sized afresh, as a zoom is laid out where it rests: the clip view keeps what scroll it can
  /// meanwhile, which is no move to tell the other Mac of.
  var resizes = false
  /// The wait for the zoom hint to go.
  var hintTimer: Task<Void, Never>?
  /// This Mac's name, as other Macs see it, for the words over a picture covered from a viewer.
  var thisMac: () -> String = { "" }
  /// What the pane's waits are timed on.
  let clock: any Clock<Duration>
  /// Whether the person asked for less motion, so the picture moves at once.
  let reduceMotion: () -> Bool
  private let leftOut: LeftOutWindow
  let input: PaneInput
  let events: PaneEvents
  let host: PaneWindow
  /// What the other Mac was told of the picture's viewport, and what holds the next.
  var report = ViewportReport()
  /// Whether all of the display is to be asked for before the part that shows.
  var wholeFirst = WholeFirst()
  private(set) var chrome: ViewerChromeState?
  private var covered = false
  /// Whether the stage takes the screen: the picture on black, its corners square.
  private(set) var takesScreen = false
  /// Fit, or 100% for any zoom past Fit.
  var scale: ViewerScale {
    zooms.zoom.scale
  }
  /// Whether macOS draws the window itself now: in the Dock while it is minimised, and on its way there and back.
  var isDrawnByMacOS = false {
    didSet {
      coverFromViewer()
    }
  }
  /// What was drawn last, so an update that changes nothing draws nothing.
  private(set) var drawn: (chrome: ViewerChromeState, note: Bool, corner: CGFloat, drop: CGFloat, color: StatusColor)?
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
  /// While the pane itself changes Fit or 100%, as a zoom to type comes or goes, so it isn't the person's choice: the
  /// zoom a zoom to type goes to, and the place it stands about, as shares of the display.
  var choosing: (zoom: PictureZoom?, about: CGPoint?)?
  /// Time on the pane's clock, which typing is timed by.
  let elapsed: () -> Duration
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
  /// The status colour, as Settings says: the ring round a Mac being controlled is drawn in it, at once.
  var statusColor = StatusColor.system {
    didSet {
      if statusColor != oldValue, let chrome {
        apply(chrome)
      }
    }
  }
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
  ///   - catchesKeys: Whether this Mac lets Echo catch keys before macOS acts on them: while Accessibility is on,
  ///     unless a test says otherwise.
  ///   - heldFlags: The modifier flags held on this Mac now, by its own keyboard or by anything that posts keys here
  ///     too: ``PaneInput/heldHere(by:)`` in the app, a test's own in a test.
  init(
    preferences: Preferences,
    leftOut: HiddenWindows,
    events: PaneEvents,
    window: PaneWindow,
    noteHold: Hold = Hold(),
    clock: any Clock<Duration> = ContinuousClock(),
    reduceMotion: @escaping () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion },
    catchesKeys: @escaping () -> Bool = { AXIsProcessTrusted() },
    heldFlags: @escaping (CGEventSourceStateID) -> NSEvent.ModifierFlags
  ) {
    self.leftOut = LeftOutWindow(leftOut)
    self.events = events
    host = window
    self.noteHold = noteHold
    elapsed = clock.elapsed()
    self.clock = clock
    self.reduceMotion = reduceMotion
    let picture = PictureView(events: events, shortcut: { preferences.controlShortcut }, window: window.window)
    self.picture = picture
    placing = PicturePlacing(picture: picture, clock: clock, reduceMotion: reduceMotion)
    input = PaneInput(
      picture: picture,
      preferences: preferences,
      window: window.window,
      onToggle: { events.event(.toggleControl) },
      controlChanged: window.controlChanged,
      catchesKeys: catchesKeys,
      heldFlags: heldFlags
    )
    super.init(frame: .zero)
    scroller.contentView = CenteringClipView()
    scroller.scrollerStyle = .overlay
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
    placing.askForPicture = { [weak self] in
      self?.askForPicture()
    }
    placing.isHeld = { [weak self] in
      guard let self else {
        return false
      }
      // A settle held for its picture lets the other Mac be asked again when it is due, however often it is held
      // afresh meanwhile.
      return report.isHeld || zoomHoldsViewport && zooms.settleHold == nil
    }
    placing.noPicture = { [events] in
      events.noPicture()
    }
    placing.revealed = { [weak self] generation, region in
      self?.revealed(generation, showing: region)
    }
    placing.spans = { [weak self] region in
      self?.restingSpans(region) ?? .zero
    }
    placing.answered = { [weak self] in
      self?.answered()
    }
    picture.isZooming = { [weak self] in
      self?.zooms.phase.isIdle == false
    }
    picture.isBeneathOthers = { [weak self] point in
      guard let self else {
        return false
      }
      let here = convert(point, from: nil)
      return [map, card, speaker].contains { $0.hitTest(here) != nil }
    }
    picture.onPalette = events.openPalette
    picture.spokenValue = { [weak self] in
      guard let self, let chrome = self.chrome else {
        return nil
      }
      return ViewerWords.pictureValue(
        chrome,
        zoom: zooms.zoom,
        fit: fitValue,
        restsAtActual: restsAtActualUnderFit,
        middle: shownPart?.middle
      )
    }
    input.palette = events.openPalette
    input.person.moved = { [weak self] in
      self?.coverFromViewer()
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
    placing.startOver()
    leaveOut()
    report.newVisit()
    wholeFirst = WholeFirst()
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
  /// the picture this Mac shares (``LeftOutWindow``). The stills, the picture kept for them and every wait for a
  /// picture go with it, as do the map, the hint and the speaker. Its last picture stays in the layer, hidden: the next
  /// visit's picture shows only once it has drawn its own (``ViewerPresenter``). The layer's contents are never set
  /// here, as a Metal layer whose contents were set by hand shows no drawable presented to it after.
  func end() {
    input.end()
    picture.pointerShape = .arrow
    stopZooming()
    placing.startOver()
    zooms.moving = MoveAsk()
    hintTimer?.cancel()
    hintTimer = nil
    hint.hide()
    map.hide()
    speaker.startOver()
    if typingDisplayChanged() {
      zooms.toFit()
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
    if !isHidden, !placing.isLeftOut {
      leaveOut()
    }
  }

  // The window is left out of the picture this Mac shares, and the picture and its stills show once every picture
  // running has, the layer only once no first picture is awaited.
  private func leaveOut() {
    leftOut.leaveOut(host.window()) { [weak self] in
      self?.placing.leftOut()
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

  // Covers the picture from a viewer controlling this Mac, or shows it again, as the rule has it (``ThirdMacRule``):
  // off the screen before this returns, so whatever macOS draws of the window next is without it.
  private func coverFromViewer() {
    let covered = !input.person.rule.mayShow(drawnBySystem: isDrawnByMacOS)
    guard covered || placing.isCovered else {
      return
    }
    placing.isCovered = covered
    if let chrome {
      apply(chrome)
    }
    CATransaction.flush()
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
  /// Another display opens at the zoom kept for it, and one of a new shape at Fit has the window follow its shape.
  func show(display: DisplayInfo) {
    let other = self.display?.id != display.id
    if let shown = self.display, shown.id != display.id {
      otherDisplay()
      if typingDisplayChanged() {
        zooms.toFit()
        picture.isScrolling = false
      }
    }
    placing.show(display: display.id)
    let reshaped = self.display?.pixelWidth != display.pixelWidth || self.display?.pixelHeight != display.pixelHeight
    if other || reshaped {
      // What lay under a part was of another display or size. The other Mac may go on with the same picture of all of
      // it at the new size, and then no first picture follows.
      placing.stills.drop()
      wholeFirst.startOver(drawsWhole: placing.drawsWhole)
    }
    self.display = display
    picture.shape = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if other {
      takeKeptZoom(of: display)
    } else if reshaped, !laysOutFit {
      relayZoom()
    }
    if reshaped, laysOutFit {
      host.reshaped(display)
    }
    relayOut()
    tellZoom()
  }

  /// Fit, or one of the other Mac's pixels per pixel here, with the picture scrolling and opening at its top left,
  /// where its menu bar is, or at the zoom a zoom to type chose about the place it stands about; the viewport is
  /// reported if it changed. While a picture of the display is placed it gets there on the settle spring, from where it
  /// shows at the speed it has; before, as a visit opens at the zoom it keeps, with Reduce Motion, or while a pinch
  /// holds the zoom, at once.
  func show(scale: ViewerScale) {
    let target: PictureZoom = scale == .fit ? .fit : choosing?.zoom ?? .zoomed(1)
    // The person's choice, also of 100% over a zoom to type past it or on its way, which then stays theirs.
    if choosing == nil, target != aimedZoom || typingSettles {
      typing.chose(scale, fit: fitValue)
      fitWaits = false
      scaleTurn &+= 1
    }
    caretScroll.stop()
    let mover: ZoomHint.Mover = choosing == nil ? .hand : .typing
    guard springs(to: target) else {
      lay(target, about: choosing?.about, by: mover)
      return
    }
    spring(to: target, about: choosing?.about, by: mover)
  }

  // Whether a zoom to type, or one back from it, is on its way.
  private var typingSettles: Bool {
    guard case .settling(_, _, _, .typing) = zooms.phase else {
      return false
    }
    return true
  }

  // Whether Fit, 100% or a zoom to type chosen gets there on the settle spring: once a picture of the display is
  // placed, without Reduce Motion, no pinch under way, and the zoom past Fit.
  private func springs(to target: PictureZoom) -> Bool {
    guard !reduceMotion(), picture.placed != nil, let fit = fitValue else {
      return false
    }
    if case .following = zooms.phase {
      return false
    }
    guard case .zoomed(let value) = target else {
      return true
    }
    return PictureZoom(value, fit: fit) != .fit
  }

  // Fit, 100% or a zoom to type laid out at once.
  private func lay(_ target: PictureZoom, about place: CGPoint?, by mover: ZoomHint.Mover) {
    stopZooming()
    let from = zooms.zoom
    let laidOut = zooms.laidOut
    let fit = fitValue
    if case .zoomed(let value) = target {
      if let place, let fit, PictureZoom(value, fit: fit) != .fit {
        lay(at: value, middle: place, fit: fit)
      } else if from == .fit || fit.map({ PictureZoom(value, fit: $0) == .fit }) == true {
        // From Fit, 100% opens at the picture's top left, where the other Mac's menu bar is; so it does from any zoom
        // where 100% is under Fit, which a zoom about the middle would only come to.
        lay(at: value, topLeft: .zero)
      } else if let fit, from != target || laidOut != target.value(fit: fit) {
        // A spring stopped on its way shows a zoom it never came to rest at: the zoom is laid out again.
        lay(at: value, middle: shownPart?.middle ?? PaneZooming.centre, fit: fit)
      }
    } else {
      zooms.toFit()
    }
    picture.isScrolling = !laysOutFit
    relayOut()
    tellFocus()
    if from != zooms.zoom || laidOut != zooms.laidOut {
      zoomMoved(by: mover)
    }
    tellZoom()
    if mover == .hand {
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
    input.send(MacCommandKeys.chord(command))
  }

  /// Opens the other Mac's Spotlight, as ⌘Space does there, from the menu named for it, while control reaches it.
  func spotlight() {
    input.send(MacCommandKeys.spotlight)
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

  /// A new session knows no size yet: the next report sends the size, whatever it is, and the waits for a picture
  /// start over for it.
  func newSession() {
    report.newSession()
    wholeFirst.startOver()
    placing.newSession()
    // Its generations are numbered afresh: a zoom out held for one of the session before's goes on.
    goOn()
  }

  /// A new generation of the picture started: placed where it shows unless it is of another display, and a part asked
  /// for while the view moves may be asked again.
  ///
  /// - Parameter started: The generation.
  /// - Returns: Whether it was placed, so its pictures may go.
  func started(_ started: StreamStarted) async -> Bool {
    zooms.moving.started()
    guard await placing.started(started, asked: zooms.ask.region) else {
      return false
    }
    zooms.placed(started)
    return true
  }

  /// Draws the overlay and the card, names the picture for VoiceOver, and routes input for the chrome's mode. The
  /// control note shows the first time control begins in a visit, and each time while the picture has the screen.
  ///
  /// - Parameter chrome: What to draw.
  func apply(_ chrome: ViewerChromeState) {
    let wasChosen = self.chrome?.chosen == .controlling
    self.chrome = chrome
    if wholeFirst.follows(chrome, drawsWhole: placing.drawsWhole) {
      pictureGaveWay()
    }
    controlMoved(from: wasChosen)
    let note = note.shows(over: chrome, hasScreen: takesScreen)
    input.route(chrome, covered: covered)
    tellFocus()
    comeBackToFit()
    fenceMayHaveOpened()
    var chrome = chrome
    // Said to whoever finds the picture gone, not to the person who sent the window into the Dock.
    if placing.isCovered, !input.person.rule.hasPerson, chrome.hasPicture {
      chrome.note = GuardNoteWords.hidden(thisMac())
    }
    let now = (chrome: chrome, note: note, corner: corner, drop: statsDrop, color: statusColor)
    if let drawn, drawn == now {
      return
    }
    drawn = now
    picture.setAccessibilityLabel(chrome.screenLabel)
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
    showOverlay(
      ViewerOverlay(
        state: chrome,
        showsControlNote: note,
        corner: corner,
        headInset: statsDrop,
        statusColor: statusColor
      )
    )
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

  // Zoomed, the picture is sized again when the new screen's scale differs, keeping the middle of what shows; a zoom
  // under way goes on from the zoom it shows.
  override func viewDidChangeBackingProperties() {
    super.viewDidChangeBackingProperties()
    if !zooms.phase.isIdle {
      zoomUnderWayMoved()
    } else if !laysOutFit {
      let before = picture.frame.size
      relayZoom()
      if before != picture.frame.size {
        laidOut = (scroller.contentSize, picture.frame.size)
        roomChanged()
      }
    }
    // The room may be the same while Fit, at this screen's pixels, overtook the zoom: the map and the menu follow.
    showMap()
    tellZoom()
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

  // The picture's corner: rounded on the card, square while the stage takes the screen.
  var corner: CGFloat {
    takesScreen ? .zero : MainLayout.screenRadius
  }

  // The card's corner of the picture, at every layout: a transfer coming or changing lays the pane out again.
  private func placeCard(in area: NSRect) {
    card.place(in: area)
    host.cardMoved()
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
