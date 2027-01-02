import EchoLink
import EchoModel
import EchoViewer
import EchoWire

/// A visit's whole state, as one value: which Mac is open and which of its visits counts, whether its sessions run,
/// and everything it shows and remembers. Each step of a visit is a transition here that says what the step takes;
/// ``Visit`` carries it out on the session, the files and the window. A Mac opened starts from fresh state, so nothing
/// of a visit, such as control or a paused picture, reaches the next; what outlives a visit is only the counts that
/// tell visits and their input apart, and the visit just left.
struct VisitState {
  /// What letting go of the Mac takes, as a visit is left or paused.
  struct Leaving: Equatable {
    /// Whether the attempt under way stops at once. Before the Mac let this device in, or while it reconnects, there
    /// is nothing to let go of or copy: the link goes now, and the prompt there with it, rather than staying until its
    /// time runs out or, on a switch, getting in beside the next visit.
    let stopsAttempt: Bool
    /// The opening of the visit left, if control was taken in it: only then may its last copy still arrive here.
    let left: Int?
  }

  /// Where the visit has got to.
  var phase = VisitPhase.connecting
  /// Whether the person watches or controls.
  var mode = ViewerMode.watching
  /// Fit, or one pixel per pixel.
  private(set) var scale = ViewerScale.fit
  /// Where the front end's own zoom stands, for one that zooms between Fit and 100% and past it, as it last said.
  private(set) var zoom = ZoomStanding.fit
  /// Whether the stats show.
  private(set) var showsStats = false
  /// How much of the picture can be seen, so a session made by a reconnect asks for and draws only as much.
  private(set) var sight = PictureSight.seen
  /// Whether connecting has lasted long enough to say so.
  private(set) var connectingShown = false
  /// Whether a paused picture has been paused long enough to say Reconnecting over it.
  private(set) var reconnectingShown = false
  /// Whether the wait shown has lasted long enough to say what to check.
  private(set) var stillWaiting = false
  /// Why Pair Again… couldn't forget the Mac at that address, as the sentence a person reads.
  var pairAgainFailed: String?
  /// Whether the other Mac had a route into the tailnet stored as the visit ended, so a dial that found nobody was also
  /// tried there.
  private(set) var routed = false
  /// While a reconnect is under way, the picture it paused and whether the person was controlling: the paused picture
  /// stays until the new session draws a frame, and control comes back with it.
  var paused: (picture: Watching, mode: ViewerMode)?
  /// A note shown for a moment, such as that the Mac's clipboard can't be read.
  private(set) var passingNote: String?
  /// Where typing the other Mac's password at its lock screen stands.
  var unlockTry = UnlockTry.ready
  /// The picture asked for again, while the ask is on its way.
  var pictureAsk: PictureAsk?
  // The system actions the other Mac couldn't carry out in this visit, each said once.
  private var refusedActions: Set<SystemAction> = []
  /// Whether Start in Control was on as the Mac was opened: control is then taken as its first picture draws, in the
  /// same step, so the window never shows it watched first.
  private(set) var startsControlled = false
  /// How the person last chose to have this Mac, as they opened it or by Watch and Take Control since: its first
  /// picture comes that way, and so does that of the visit tried again; nil while they chose neither, when Start in
  /// Control says.
  var lastChosen: ViewerMode?
  /// The display the person chose, shown again after a reconnect.
  var chosenDisplay: UInt32?
  /// The display the Mac always opens on, as found among its displays before the first picture; one the person chose
  /// stands over it.
  var keptDisplay: UInt32?
  /// Whether the person took control in this visit: only then does a copy made there come back here.
  var tookControl = false
  /// The display asked of the other Mac in this connection, so it is asked once, not again with every update.
  var requested: UInt32?
  /// The display the person switched to, until the Mac's start of its newest viewport answers it: meanwhile the Mac may
  /// be on its way to a display asked for in between, so no input lands at a place.
  var displaySwitch: DisplaySwitch?
  /// Whether nothing was asked of the window yet in this session: the first ask says it is of a new session, whichever
  /// display it is of, so the window numbers its pictures afresh.
  var freshSession = false
  /// How many times the person chose another display than the one showing in this visit, which tells a drop aimed at
  /// one display from one aimed at another, even one chosen and chosen back.
  var displaySwitches = 0
  /// Whether the visit's picture has the card: set as its first picture draws, cleared only as the visit ends or
  /// starts again, so a lock or a reconnect mid-visit never brings the sidebar back.
  var onStage = false
  /// What counts the links of the visit's sessions before the one now, so the count goes on across a reconnect, a
  /// standby, a pause and an ended visit opened again, and takes in what a session giving way still carries.
  var earlier: [LinkTally] = []
  /// Bumped each time the person tries to use the picture while only watching, so Control bounces once.
  private(set) var pulse = 0
  /// Bumped each time the person's own choice switches between watching and controlling.
  var switches = 0
  /// What Echo took control for, as the person asked for it by name while watching, until they choose Watch or
  /// Control themselves or the visit ends.
  var takenFor: TakeReason?
  /// Whether control came with the visit's first picture, as Settings' Start in Control says, and the person
  /// hasn't chosen Watch or Control themselves since.
  var cameControlled = false
  /// The first picture the visit is on its way to, and the time since its dial began, until it draws or the visit
  /// stops trying.
  var first: (picture: FirstPicture, since: @Sendable () -> Duration)?
  /// The wait the window shows, whose patience is counted down.
  private(set) var waited: VisitWait?

  /// The Mac open, until its visit is left; nil while there is none.
  private(set) var opened: VisitOpened?
  /// The paired Mac a session of this visit got into, from then until the visit is left or starts afresh, whether that
  /// session lasts.
  var gotInto: KeyHash?
  /// Whether the visit's sessions run, one after another: from the Mac being opened, or tried again, until the visit
  /// is left, paused or told the codes differ. An ended visit ran out of sessions by itself.
  private(set) var runs = false
  /// The opening of the visit just left or paused, for the moment its last copy may still arrive, if control was taken
  /// in it.
  var leaving: Int?
  // Counts each visit, and each time one goes on cut off from its session.
  private var serials = 0
  // Counts each input made, which a visit's input belongs to, as a visit keeps its input when paired again.
  private var inputs = 0

  /// A fresh visit's state.
  ///
  /// - Parameter showsStats: Whether the stats show.
  init(showsStats: Bool = false) {
    self.showsStats = showsStats
  }

  /// The other Mac couldn't carry out a system action: whether that is said, which it is the first time in the visit.
  ///
  /// - Returns: Whether to say it.
  mutating func refused(_ action: SystemAction) -> Bool {
    refusedActions.insert(action).inserted
  }

  /// Opens a Mac: a new visit starts from nothing of the last, watching, fitted and drawing, under the next serial.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as it was asked for.
  ///   - showsStats: Whether the visit opens with the stats showing.
  mutating func open(_ mac: VisitOpened, showsStats: Bool) {
    self = fresh(showsStats: showsStats)
    opened = mac
    cutOff()
    opened?.opening = serials
    runs = true
  }

  /// A Mac is opened, or opened again, as Start in Control says now, whatever it said at a try before.
  ///
  /// - Parameter chosen: Whether it is on.
  mutating func startControlled(_ chosen: Bool) {
    startsControlled = chosen
  }

  /// The person asked to watch or to control the Mac being opened, whatever Start in Control says. Nothing once a
  /// picture has the stage.
  ///
  /// - Parameter mode: What they asked for.
  mutating func open(in mode: ViewerMode) {
    if !onStage {
      lastChosen = mode
    }
  }

  /// The person went elsewhere while the Mac still connects: control they asked for isn't taken as its first picture
  /// comes. Nothing once it has, or once the visit ended, which only they open again.
  mutating func wentElsewhere() {
    if !onStage, !isEnded {
      dropControlChosen()
    }
  }

  /// Whether the first picture is to come controlled, where the Mac allows it then.
  var opensControlled: Bool {
    lastChosen.map { $0 == .controlling } ?? startsControlled
  }

  // Control the person chose is not taken again by itself, where watching they chose stays.
  private mutating func dropControlChosen() {
    if lastChosen == .controlling {
      lastChosen = nil
    }
  }

  /// Leaves the visit: nothing of it stays, for the View menu or a scale chosen after it.
  ///
  /// - Returns: What letting go of the Mac takes; nil when there was no visit.
  mutating func leave() -> Leaving? {
    guard opened != nil else {
      return nil
    }
    let leaving = letGo()
    self = fresh()
    return leaving
  }

  /// Pauses the visit as this device leaves it for a while: its sessions stop, and it goes on under a new serial, so
  /// nothing more of the paused session reaches it. A picture shown pauses as after a drop, and a visit the Mac hadn't
  /// let in yet shows Connecting at once as it carries on.
  ///
  /// - Returns: What letting go of the Mac takes; nil when no session ran to pause.
  mutating func pause() -> Leaving? {
    guard opened != nil, runs, !isEnded else {
      return nil
    }
    let leaving = letGo()
    passingNote = nil
    first = nil
    cutOff()
    if let wasIn = watched {
      retry(from: wasIn)
    } else {
      again()
    }
    return leaving
  }

  /// The paused visit comes back watched, by itself and not by the person's hand, so it counts as no switch of theirs.
  ///
  /// - Returns: Whether the person had control, or had asked for it.
  mutating func giveBackPaused() -> Bool {
    let had = chosen == .controlling || !onStage && opensControlled
    paused?.mode = .watching
    mode = .watching
    takenFor = nil
    dropControlChosen()
    startsControlled = false
    return had
  }

  /// Carries on with the paused visit. Where the Mac last answered is forgotten: a phone put away at work and taken out
  /// at home would go on reaching it at its tailnet route, which answers there too, rather than by its local name.
  ///
  /// - Returns: Whether it was paused, and its sessions run again.
  mutating func resume() -> Bool {
    guard opened != nil, !runs, !isEnded else {
      return false
    }
    opened?.answered = nil
    runs = true
    return true
  }

  /// The person opens the same Mac again after the visit ended, under the same serial.
  ///
  /// - Returns: Whether the visit had ended, and its sessions run again.
  mutating func tryAgain() -> Bool {
    guard isEnded else {
      return false
    }
    again()
    runs = true
    return true
  }

  /// The person here said the codes differ: the visit's sessions stop, and it goes on under a new serial, so nothing
  /// more of that connection reaches it.
  ///
  /// - Returns: Whether a code was being compared.
  mutating func codesDiffer() -> Bool {
    guard case .waiting(_, matched: false) = phase, opened != nil else {
      return false
    }
    runs = false
    cutOff()
    return true
  }

  /// The person said the codes match, so the window shows them matched while the other Mac lets this one in.
  ///
  /// - Returns: Whether a pairing was waiting.
  mutating func codesMatched() -> Bool {
    guard case .waiting(let code, _) = phase else {
      return false
    }
    phase = .waiting(code, matched: true)
    return true
  }

  /// The key pinned at the Mac's address was forgotten: the visit opens it with no key to expect, under a new serial
  /// and counting its data from nothing, as a visit opened anew does. Control the person asked for of the Mac before is
  /// not taken of one paired just now, nor is a display they chose on it asked for; whether Start in Control takes it
  /// is said anew (``startControlled(_:)``).
  ///
  /// - Parameter serial: The visit that asked, which must still be the one shown.
  /// - Returns: Whether it is, and its sessions run again.
  mutating func pairAgain(from serial: Int) -> Bool {
    guard isCurrent(serial) else {
      return false
    }
    cutOff()
    opened?.key = nil
    dropControlChosen()
    chosenDisplay = nil
    again()
    earlier = []
    runs = true
    return true
  }

  /// The key pinned at the Mac's address couldn't be forgotten.
  ///
  /// - Parameters:
  ///   - why: The sentence a person reads.
  ///   - serial: The visit that asked, which must still be the one shown.
  /// - Returns: Whether it is, and says why.
  mutating func pairAgainFailed(_ why: String, from serial: Int) -> Bool {
    guard isCurrent(serial) else {
      return false
    }
    pairAgainFailed = why
    return true
  }

  /// A visit left has let go of its session and files, so no last copy of its comes any more. Another left since
  /// is still waited on.
  ///
  /// - Parameter left: The opening of the visit left, if control was taken in it.
  mutating func drained(left: Int?) {
    if let left, leaving == left {
      leaving = nil
    }
  }

  /// An input is made for the visit: only the newest one sends.
  ///
  /// - Returns: Which input it is.
  mutating func beginInput() -> Int {
    inputs += 1
    return inputs
  }

  /// Whether an input is the newest made, so a late send from one left behind never reaches the next session.
  ///
  /// - Parameter input: Which input, as ``beginInput()`` counted it.
  /// - Returns: Whether it sends.
  func sends(input: Int) -> Bool {
    inputs == input
  }

  /// Whether input that lands at a place goes: only once a picture of the display asked for has drawn, of the start the
  /// Mac made for the newest viewport of a display switch or a later one, so a click aimed at the picture of the
  /// display before, or at that of a viewport the Mac has since gone on from, never lands on another.
  var placesInput: Bool {
    guard case .connected(let watching) = phase, let drawn = watching.drawnDisplay,
      displaySwitch.map({ $0.answered(by: watching.stream) }) ?? true
    else {
      return false
    }
    return drawn == (requested ?? watching.display?.id)
  }

  /// Whether a start of the Mac's may be placed: any while no display switch waits, or while none of its viewports went
  /// out; else only the start of its newest viewport or a later one.
  ///
  /// - Parameter start: The start.
  /// - Returns: Whether it may.
  func answersSwitch(_ start: StreamStarted) -> Bool {
    displaySwitch.map { $0.ask == nil || $0.answered(by: start) } ?? true
  }

  /// Where a place on the picture lands now: the display drawn and how many times another was chosen; nil while input
  /// that lands at a place doesn't go.
  var place: DisplayPlace? {
    guard placesInput, case .connected(let watching) = phase, let drawn = watching.drawnDisplay else {
      return nil
    }
    return DisplayPlace(display: drawn, switches: displaySwitches)
  }

  /// Whether input aimed at a place still lands there: only while no other display was chosen since, and the display
  /// the session shows, or asked for, is the one it was aimed at; not the one chosen before, which may have gone, as
  /// when the Mac fell back to its first display. While no session has said yet which display it shows, the one chosen
  /// counts, and with none chosen it still lands, as nothing was chosen meanwhile.
  ///
  /// - Parameter aimed: Where it was aimed.
  /// - Returns: Whether it still lands there.
  func stillAimed(at aimed: DisplayPlace) -> Bool {
    guard aimed.switches == displaySwitches else {
      return false
    }
    guard let shown = shownOrAsked else {
      return true
    }
    return shown == aimed.display
  }

  /// Whether the session in started the picture of the display a drop is judged against (``stillAimed(at:)``), so the
  /// other Mac shows it: until it does, nothing is offered at a place.
  var knowsShownDisplay: Bool {
    startedAsked
  }

  // The display the session shows or was asked for; while none is in, the one chosen or last watched.
  private var shownOrAsked: UInt32? {
    if case .connected(let watching) = phase {
      requested ?? watching.display?.id
    } else {
      chosenDisplay ?? watched?.display?.id
    }
  }

  /// The person ticked Always Open on This Display: this visit stays on it too, whichever display they chose before,
  /// unless a switch to another is on its way. One asked for and gone since is no switch.
  ///
  /// - Parameter id: The display's id.
  mutating func stay(on id: UInt32) {
    let asked = shownOrAsked.flatMap(display)
    if asked == nil || asked?.id == id {
      chosenDisplay = id
    }
  }

  /// Whether the Mac started the picture of the display asked for, drawn or not: a place it names from now is of that
  /// display.
  var startedAsked: Bool {
    guard case .connected(let watching) = phase, let started = watching.stream?.display,
      displaySwitch.map({ $0.answered(by: watching.stream) }) ?? true
    else {
      return false
    }
    return started == (requested ?? watching.display?.id)
  }

  /// The Mac is paired from here on, so the code scanned is let go and a reconnect goes by its key. A visit opened
  /// with no key to expect is from here on the paired Mac's whose key let this device in, under the name that Mac
  /// gives itself. Where its link reached it is kept too.
  ///
  /// - Parameter watching: What the session that got in shows.
  /// - Returns: Whether the visit learned which paired Mac it is.
  mutating func letIn(_ watching: Watching) -> Bool {
    opened?.invite = nil
    if let reachedAt = watching.reachedAt {
      opened?.answered = reachedAt
    }
    guard opened?.key == nil, let key = watching.key else {
      return false
    }
    opened?.key = key
    opened?.name = watching.name
    return true
  }

  /// The visit ended by itself: nothing stays paused, the person watches, and no first picture is counted. A code
  /// scanned is kept only while asking again with it can still help.
  ///
  /// - Parameter ending: Why.
  mutating func end(_ ending: ViewerEnding) {
    if let opened, !ScannedCode.isKept(after: ending, age: opened.codeAge()) {
      self.opened?.invite = nil
    }
    onStage = false
    paused = nil
    phase = .ended(ending)
    mode = .watching
    takenFor = nil
    first = nil
  }

  /// The wait the window shows is looked at again: one that began, changed or ended is counted from now, with
  /// nothing said of how long it has lasted. A paused visit's is counted from its return, not from leaving.
  ///
  /// - Returns: Whether the wait moved on, so ``waited`` is counted down afresh.
  mutating func waitMovedOn() -> Bool {
    let wait = VisitWait(shownPhase)
    guard runs || isEnded, wait != waited else {
      return false
    }
    waited = wait
    reconnectingShown = false
    stillWaiting = false
    return true
  }

  /// The same visit starts afresh, as the person opens the Mac again after it ended, or as a pause finds it not yet let
  /// in: it shows Connecting at once, with nothing of an ending left, no note from before, and watching, so nothing
  /// copied there is written here until control is taken again. The display the Mac always opens on is looked up again,
  /// and the Mac is dialled where it was asked.
  mutating func again() {
    opened?.answered = nil
    onStage = false
    keptDisplay = nil
    passingNote = nil
    phase = .connecting
    connectingShown = true
    reconnectingShown = false
    stillWaiting = false
    pairAgainFailed = nil
    paused = nil
    gotInto = nil
    mode = .watching
    takenFor = nil
    cameControlled = false
    tookControl = false
  }

  /// Fit, or one pixel per pixel, from now on.
  ///
  /// - Parameter next: The scale.
  mutating func show(scale next: ViewerScale) {
    scale = next
    zoom = ZoomStanding(scale: next, between: false, zoomsIn: zoom.zoomsIn, zoomsOut: next != .fit)
  }

  /// The front end's own zoom moved, and stands as said from now on: Fit, 100%, or between them.
  ///
  /// - Parameter standing: Where it stands.
  mutating func zoomed(_ standing: ZoomStanding) {
    scale = standing.scale
    zoom = standing
  }

  /// Shows the stats, or hides them.
  ///
  /// - Parameter shown: Whether they show.
  mutating func showStats(_ shown: Bool) {
    showsStats = shown
  }

  /// How much of the picture can be seen may have changed.
  ///
  /// - Parameter sight: How much.
  mutating func see(_ sight: PictureSight) {
    self.sight = sight
  }

  /// The person tried to use the picture while only watching, so Control bounces once more.
  mutating func pulsed() {
    pulse += 1
  }

  /// Connecting has lasted long enough to say so.
  mutating func connectingLasted() {
    connectingShown = true
  }

  /// A paused picture has been paused long enough to say Reconnecting over it.
  mutating func reconnectingLasted() {
    reconnectingShown = true
  }

  /// The wait shown has lasted long enough to say what to check.
  mutating func waitLasted() {
    stillWaiting = true
  }

  /// A note shows for a moment, in place of any shown before.
  ///
  /// - Parameter note: The sentence a person reads.
  mutating func show(note: String) {
    passingNote = note
  }

  /// The note's moment passed.
  mutating func notePassed() {
    passingNote = nil
  }

  /// The visit ended with the other Mac's routes into the tailnet read, so a dial that found nobody was also tried
  /// there if it had any.
  ///
  /// - Parameter any: Whether it had a route stored.
  mutating func routesRead(any: Bool) {
    routed = any
  }

  /// A first picture is counted from now, or none is.
  ///
  /// - Parameter first: The first picture on its way and the time since its dial began; nil when nothing counts it.
  mutating func count(_ first: (picture: FirstPicture, since: @Sendable () -> Duration)?) {
    self.first = first
  }

  // The visit's hold on the Mac ends, as it is left or paused: its sessions stop, and only a visit in which control
  // was taken is waited on for a last copy. Only a session the Mac has in now has one to send.
  private mutating func letGo() -> Leaving {
    let stopsAttempt =
      switch phase {
      case .connected, .ended: false
      case .connecting, .waiting, .reconnecting: true
      }
    leaving = tookControl ? opened?.opening : nil
    runs = false
    waited = nil
    return Leaving(stopsAttempt: stopsAttempt, left: leaving)
  }

  // The visit goes on under the next serial, so nothing a session begun before reaches it.
  private mutating func cutOff() {
    serials += 1
    opened?.serial = serials
  }

  // A fresh state that keeps only what outlives a visit.
  private func fresh(showsStats: Bool = false) -> VisitState {
    var next = VisitState(showsStats: showsStats)
    next.serials = serials
    next.inputs = inputs
    next.leaving = leaving
    return next
  }
}
