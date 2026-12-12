import EchoLink
import EchoUI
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
    /// Whether the attempt under way stops at once. Before the Mac let this device in there is nothing to let go of
    /// or copy: the link goes now, and the prompt there with it, rather than staying until its time runs out or, on a
    /// switch, getting in beside the next visit.
    let stopsAttempt: Bool
    /// The serial of the visit left, if control was taken in it: only then may its last copy still arrive here.
    let left: Int?
  }

  /// Where the visit has got to.
  var phase = VisitPhase.connecting
  /// Whether the person watches or controls.
  var mode = ViewerMode.watching
  /// Fit, or one pixel per pixel.
  var scale = ViewerScale.fit
  /// Whether the stats show.
  var showsStats = false
  /// Whether the window can be seen, so a session made by a reconnect draws only while it can.
  var pictureVisible = true
  /// Whether connecting has lasted long enough to say so.
  var connectingShown = false
  /// Whether a paused picture has been paused long enough to say Reconnecting over it.
  var reconnectingShown = false
  /// Whether the wait shown has lasted long enough to say what to check.
  var stillWaiting = false
  /// Why Pair Again… couldn't forget the Mac at that address, as the sentence a person reads.
  var pairAgainFailed: String?
  /// Whether the other Mac had a route into the tailnet stored as the visit ended, so a dial that found nobody was also
  /// tried there.
  var routed = false
  /// While a reconnect is under way, the picture it paused and whether the person was controlling: the paused picture
  /// stays until the new session draws a frame, and control comes back with it.
  var paused: (picture: Watching, mode: ViewerMode)?
  /// A note shown for a moment, such as that the Mac's clipboard can't be read.
  var passingNote: String?
  // The system actions the other Mac couldn't carry out in this visit, each said once.
  private var refusedActions: Set<SystemAction> = []
  /// The display the person chose, shown again after a reconnect.
  var chosenDisplay: UInt32?
  /// Whether the person took control in this visit: only then does a copy made there come back here.
  var tookControl = false
  /// The display asked of the other Mac in this connection, so it is asked once, not again with every update.
  var requested: UInt32?
  /// Whether the visit's picture has the card: set as its first picture draws, cleared only as the visit ends or
  /// starts again, so a lock or a reconnect mid-visit never brings the sidebar back.
  var onStage = false
  /// What counts the links of the visit's sessions before the one now, so the count goes on across a reconnect, a
  /// standby, a pause and an ended visit opened again, and takes in what a session giving way still carries.
  var earlier: [LinkTally] = []
  /// Bumped by a click on the picture while watching, so Control bounces once.
  var pulse = 0
  /// The first picture the visit is on its way to, and the time since its dial began, until it draws or the visit
  /// stops trying.
  var first: (picture: FirstPicture, since: @Sendable () -> Duration)?
  /// The wait the window shows, whose patience is counted down.
  private(set) var waited: VisitWait?

  /// The Mac open, until its visit is left; nil while there is none.
  private(set) var opened: VisitOpened?
  /// Whether the visit's sessions run, one after another: from the Mac being opened, or tried again, until the visit
  /// is left, paused or told the codes differ. An ended visit ran out of sessions by itself.
  private(set) var runs = false
  /// The serial of the visit just left or paused, for the moment its last copy may still arrive, if control was taken
  /// in it.
  private(set) var leaving: Int?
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

  /// Whether a Mac asked for is the one under way, at its address or wherever else a look found it: it only comes
  /// forward. A visit that ended gives way instead.
  ///
  /// - Parameters:
  ///   - address: The address asked for.
  ///   - key: The key the Mac there was paired with, if it was.
  /// - Returns: Whether the visit under way is to that Mac.
  func isVisiting(_ address: String, key: KeyHash?) -> Bool {
    guard let opened, !isEnded else {
      return false
    }
    return opened.address == address || opened.choiceID == ListedMac.choiceID(key: key, address: address)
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
    runs = true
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

  /// Carries on with the paused visit.
  ///
  /// - Returns: Whether it was paused, and its sessions run again.
  mutating func resume() -> Bool {
    guard opened != nil, !runs, !isEnded else {
      return false
    }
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

  /// The Mac whose pinned key Pair Again… forgets: the one open, while its visit ended on another key.
  var pairsAgain: VisitOpened? {
    guard case .ended(.otherKey) = phase else {
      return nil
    }
    return opened
  }

  /// The key pinned at the Mac's address was forgotten: the visit opens it with no key to expect, under a new serial
  /// and counting its data from nothing, as a visit opened anew does.
  ///
  /// - Parameter serial: The visit that asked, which must still be the one shown.
  /// - Returns: Whether it is, and its sessions run again.
  mutating func pairAgain(from serial: Int) -> Bool {
    guard isCurrent(serial) else {
      return false
    }
    cutOff()
    opened?.key = nil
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
  /// - Parameter left: The serial it was left under, if control was taken in it.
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

  /// Whether a serial is the visit's now, so what a session left behind still says changes nothing.
  ///
  /// - Parameter serial: The serial a session, a question or a wait began under.
  /// - Returns: Whether it is.
  func isCurrent(_ serial: Int) -> Bool {
    opened?.serial == serial
  }

  /// The Mac is paired from here on, so the code scanned is let go and a reconnect goes by its key. A visit opened
  /// with no key to expect is from here on the paired Mac's whose key let this device in, under the name that Mac
  /// gives itself.
  ///
  /// - Parameter watching: What the session that got in shows.
  /// - Returns: Whether the visit learned which paired Mac it is.
  mutating func letIn(_ watching: Watching) -> Bool {
    opened?.invite = nil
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
    first = nil
  }

  /// The wait the window shows is looked at again: one that began, changed or ended is counted from now, with
  /// nothing said of how long it has lasted.
  ///
  /// - Returns: Whether the wait moved on, so ``waited`` is counted down afresh.
  mutating func waitMovedOn() -> Bool {
    let wait = VisitWait(shownPhase)
    guard wait != waited else {
      return false
    }
    waited = wait
    reconnectingShown = false
    stillWaiting = false
    return true
  }

  /// No wait is counted for now: a paused visit's is counted from its return, not from leaving.
  mutating func stopCounting() {
    waited = nil
  }

  // The visit's hold on the Mac ends, as it is left or paused: its sessions stop, and only a visit in which control
  // was taken is waited on for a last copy.
  private mutating func letGo() -> Leaving {
    let stopsAttempt = !isLetIn && !isEnded
    leaving = tookControl ? opened?.serial : nil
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
