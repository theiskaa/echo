import CoreGraphics
import EchoFront
import EchoUI
import EchoViewer
import EchoWire
import Observation
import QuartzCore

/// Where every visit's picture shows on this device, as the Mac's picture pane is there, and what the stage's view
/// (``StageView``) reads: the layer the picture is drawn into, which outlives each visit, as a visit draws into it
/// through one renderer for all its reconnects; the picture's shape and Fit or 100%, as the visit last said; the
/// visit's chrome, which says what VoiceOver reads of the picture, and where its input goes (``StageInput``); the
/// control note, shown for a moment the first time control begins in a visit; and, while something covers the foot of
/// the picture's room, as the keys row, how far the picture's card rises at Fit to keep the place the person works at
/// clear of it (``KeyboardLift``), the place being where they last clicked. It tells the Mac the stage's size once per
/// size, and nothing while held.
@Observable
final class StagePane {
  /// The size in pixels of the display whose picture shows, which gives the picture its shape: known once the Mac says
  /// which display it shows, kept while a dropped or paused link is tried again, and nil once the visit ends.
  private(set) var shape: CGSize?
  /// Fit, or 100%.
  private(set) var scale = ViewerScale.fit
  /// The visit as its window draws it, while one is under way.
  private(set) var chrome: ViewerChromeState?
  /// Whether the control note shows over the picture.
  private(set) var noteShown = false
  /// The line about how the scene last left, while it plays at the picture's foot.
  private(set) var switchLine: SwitchHint?
  /// How many times a line at the picture's foot has been asked to play: each switch line plays it again.
  private(set) var linePlays = 0
  /// Whether the tip about pasting without being asked shows over the keys row.
  private(set) var pasteTip = false
  /// How far the picture's card rises at Fit, in points; none at 100%, where the picture already fills its room.
  private(set) var lift: CGFloat = 0
  /// How far up from the foot of the picture's room what covers it reaches, while something does: at 100% the stage
  /// lets the picture scroll clear of it.
  private(set) var cover: CGFloat?
  /// The layer the picture is drawn into.
  @ObservationIgnored let metalLayer = CAMetalLayer()
  /// Where the person's keys, clicks and scrolls on the stage go.
  @ObservationIgnored let input: StageInput
  /// What the stage tells whoever runs its visits, set once they attach.
  @ObservationIgnored var events = StageEvents.none {
    didSet { input.events = events }
  }
  @ObservationIgnored private let clock: any Clock<Duration>
  @ObservationIgnored private var viewport = StageViewport()
  // Whether a new shape waits for the stage to lay out at it, so the size it ends at is the one told.
  @ObservationIgnored private var reshaping = false
  // When the control note shows, and the wait before it fades.
  @ObservationIgnored private var noteRule = ControlNoteRule()
  @ObservationIgnored private var noteTimer: Task<Void, Never>?
  // The wait before the switch line is let go, once it has played.
  @ObservationIgnored private var lineTimer: Task<Void, Never>?
  @ObservationIgnored private var tipTimer: Task<Void, Never>?
  // The picture's room, as the window last measured it.
  @ObservationIgnored private var room: CGSize?
  // Where the person last worked on the picture, as a share of its height: where they last clicked.
  @ObservationIgnored private var place: CGFloat?

  /// Creates the pane, its layer set as the Mac's is.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard, read inside the stage's paste.
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What the control note, the switch line and key repeats are timed on.
  init(clipboard: MobileClipboard, choice: @escaping () -> KeyboardChoice, clock: any Clock<Duration>) {
    self.clock = clock
    input = StageInput(clipboard: clipboard, choice: choice, clock: clock)
    PictureLayer.setUp(metalLayer)
  }

  /// Fit or 100%, as a pinch asks: the visit is asked for it.
  ///
  /// - Parameter scale: The scale.
  func pick(_ scale: ViewerScale) {
    events.scale(scale)
  }

  isolated deinit {
    noteTimer?.cancel()
    lineTimer?.cancel()
  }

  /// What the stage says over the visit's picture now.
  var lines: StageLines {
    StageLines(noteShown: noteShown, switchLine: switchLine, plays: linePlays)
  }

  /// Plays the line about how the scene left at the picture's foot. Once it has played it is let go, so the line
  /// there, should it play again in this visit, is the control shortcut's.
  ///
  /// - Parameter line: The line.
  func play(_ line: SwitchHint) {
    switchLine = line
    linePlays += 1
    lineTimer?.cancel()
    // Unstructured: the line is let go once it has played; a new line or the visit ending cancels the wait.
    lineTimer = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.hintLength)) != nil, !Task.isCancelled else {
        return
      }
      self?.switchLine = nil
    }
  }

  /// Shows the tip about pasting without being asked over the keys row, for as long as it takes to read.
  func showPasteTip() {
    pasteTip = true
    tipTimer?.cancel()
    // Unstructured: the tip goes once it has been read; showing it again, its button or the visit ending cancel the
    // wait.
    tipTimer = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.tipLength)) != nil, !Task.isCancelled else {
        return
      }
      self?.pasteTip = false
    }
  }

  /// The tip about pasting goes, as its button took the person to Settings or the visit ended.
  func hidePasteTip() {
    tipTimer?.cancel()
    tipTimer = nil
    pasteTip = false
  }

  /// A visit begins, or carries on after a pause: it tells its size afresh once the Mac says which display it shows.
  ///
  /// - Parameter input: The visit's input.
  func begin(_ input: ViewerInput) {
    self.input.begin(input)
    viewport.newVisit()
  }

  /// The visit ended: the picture has its whole room again, at Fit, and nothing is told until a display of the next.
  func end() {
    shape = nil
    scale = .fit
    chrome = nil
    input.end()
    hideNote()
    noteRule.newVisit()
    lineTimer?.cancel()
    switchLine = nil
    hidePasteTip()
    _ = endReshaping()
    viewport.newVisit()
    place = nil
    relift()
  }

  /// A new session began, which knows no size yet.
  func newSession() {
    viewport.newSession()
  }

  /// The Mac shows `display`, which gives the picture its shape. A shape new to the stage is laid out first, and the
  /// size the stage ends at is told then: the stage's last size would ask the Mac for a picture it doesn't fit.
  ///
  /// - Parameter display: The display.
  func show(display: DisplayInfo) {
    let pixels = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    if pixels != shape {
      shape = pixels
      if !reshaping {
        reshaping = true
        viewport.hold(.fitting)
      }
      relift()
    }
    tell(viewport.shows(display.id))
  }

  /// Fit, or 100%.
  ///
  /// - Parameter scale: Which.
  func show(scale: ViewerScale) {
    if scale != self.scale {
      self.scale = scale
      relift()
    }
  }

  /// The window measured the picture's room.
  ///
  /// - Parameter room: Its size, in points.
  func room(_ room: CGSize) {
    self.room = room
    relift()
  }

  /// The window measured how far up from the foot of the picture's room what covers it reaches.
  ///
  /// - Parameter cover: How far, in points; nil while nothing covers it.
  func covered(_ cover: CGFloat?) {
    if cover != self.cover {
      self.cover = cover
    }
    relift()
  }

  /// The person clicked `point` of the picture: the place they work at, which the picture keeps clear of what covers
  /// its room's foot. Only a click, never the pointer passing, so the picture doesn't creep under a pointer resting
  /// near the row.
  ///
  /// - Parameters:
  ///   - point: Where, in the picture's own points from its top left.
  ///   - picture: The picture's size.
  func place(_ point: CGPoint, in picture: CGSize) {
    guard picture.height > 0 else {
      return
    }
    place = point.y / picture.height
    relift()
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
    if noteRule.drawn(chrome, hasScreen: false) {
      showNote()
    } else if !ControlNoteRule.shows(chrome) {
      hideNote()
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
    tell(viewport.ask())
  }

  /// The stage laid out, at the size it draws the picture at: a new shape waiting for it is told now.
  ///
  /// - Parameter pixels: The size in pixels the picture is drawn at.
  func resize(_ pixels: CGSize) {
    let resized = viewport.resized(pixels)
    tell(reshaping ? endReshaping() : resized)
  }

  /// Whether the person is resizing the window by hand: nothing is told meanwhile, and the size it ends at once done.
  ///
  /// - Parameter resizing: Whether they are.
  func resizing(_ resizing: Bool) {
    if resizing {
      viewport.hold(.resizing)
    } else {
      tell(viewport.release(.resizing))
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
      viewport.hold(.background)
    } else {
      tell(viewport.release(.background))
    }
  }

  private func showNote() {
    noteShown = true
    noteTimer?.cancel()
    // Unstructured: the note holds a moment, then fades; control stopping or the visit ending cancels it.
    noteTimer = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.noteHold)) != nil, !Task.isCancelled else {
        return
      }
      self?.hideNote()
    }
  }

  private func hideNote() {
    noteTimer?.cancel()
    noteTimer = nil
    if noteShown {
      noteShown = false
    }
  }

  // How far the card rises now: at Fit, as the place, the cover and the picture's frame in its room stand.
  private func relift() {
    var next: CGFloat = 0
    if scale == .fit, let room {
      let frame = PictureFit.frame(display: shape ?? .zero, in: room)
      let place = place.map { frame.minY + $0 * frame.height }
      let cover = cover.map { room.height - $0 }
      next = KeyboardLift.lift(lift, place: place, cover: cover, bottom: frame.maxY)
    }
    if next != lift {
      lift = next
    }
  }

  // The stage is laid out at the new shape, or the visit it was for ended.
  private func endReshaping() -> Viewport? {
    guard reshaping else {
      return nil
    }
    reshaping = false
    return viewport.release(.fitting)
  }

  // Tells the visit a viewport, when there is one to tell, with a line in the log for each: every size told may start
  // the Mac's picture afresh, so a run on a device counts them.
  private func tell(_ viewport: Viewport?) {
    guard let viewport else {
      return
    }
    Log.stage.notice("Told the Mac a viewport: \(viewport.width) × \(viewport.height) on display \(viewport.display)")
    events.resized(viewport)
  }
}
