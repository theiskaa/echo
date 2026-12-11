import EchoLink
import EchoUI
import EchoViewer
import EchoWire

/// Everything one visit shows and remembers, apart from the window and the session themselves. Each visit starts from
/// a fresh one, so nothing of a visit, such as control or a paused picture, reaches the next.
struct VisitState {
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
  /// Whether the code the visit began with could still be tried as the visit ended: its minute wasn't over.
  var codeGood = false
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

  /// What the person chose: while a reconnect is under way, what comes back with the picture.
  var chosen: ViewerMode {
    paused?.mode ?? mode
  }

  /// Whether the visit ended, and shows how.
  var isEnded: Bool {
    guard case .ended = phase else {
      return false
    }
    return true
  }

  /// Whether the menu bar says the Mac is being opened: while connecting or pairing, until a session knows the display
  /// it shows, and over a paused picture only once the window says Reconnecting over it too, so a silence a standby
  /// link takes over quickly changes nothing there.
  var isOpening: Bool {
    switch phase {
    case .connecting, .waiting:
      true
    case .reconnecting(let watching) where ReconnectRule.reopens(watching):
      true
    case .reconnecting:
      reconnectingShown
    case .connected(let watching) where watching.silent || paused != nil:
      reconnectingShown
    case .connected(let watching):
      watching.display == nil
    case .ended:
      false
    }
  }

  /// Whether the Mac let this device in: the visit shows its picture, or tries again for it after a drop or a pause.
  var isLetIn: Bool {
    watched != nil
  }

  /// What the window shows of the Mac while in or reconnecting.
  var watched: Watching? {
    switch phase {
    case .connected(let watching), .reconnecting(let watching): watching
    default: nil
    }
  }

  /// Watches or controls from now on. Watching holds when a paused picture comes back, so control given back while
  /// paused stays given back.
  ///
  /// - Parameter next: Watching or controlling.
  mutating func choose(_ next: ViewerMode) {
    mode = next
    if next == .controlling {
      tookControl = true
    } else {
      paused?.mode = .watching
    }
  }

  /// The person chose one of the Mac's displays: it is asked for now, and again after a reconnect.
  ///
  /// - Parameter index: Its place among the displays the Mac has.
  /// - Returns: What to ask of the window, or nil when there is no such display.
  mutating func choose(display index: Int) -> DisplayAsk? {
    guard let displays = watched?.displays, displays.indices.contains(index) else {
      return nil
    }
    chosenDisplay = displays[index].id
    requested = displays[index].id
    return DisplayAsk(display: displays[index], newSession: false, actualSize: scale == .actual)
  }

  /// A new session starts, on the Mac's first display: nothing has been asked of it yet.
  mutating func startSession() {
    requested = nil
  }

  /// A session that was let in ended, its link dropped or handed over to a standby: the picture pauses, and the person
  /// watches until it comes back.
  ///
  /// - Parameter wasIn: What the visit showed when the link ended.
  mutating func retry(from wasIn: Watching) {
    // A reconnect that got in and dropped before drawing keeps the picture paused before it, not its own empty one:
    // `paused` is set exactly while nothing has drawn since the drop.
    let picture = paused?.picture ?? wasIn
    paused = (picture, paused?.mode ?? mode)
    phase = .reconnecting(picture)
    mode = .watching
  }

  /// This device left the visit for a while: a picture shown pauses as after a drop, and a visit the Mac hadn't let in
  /// yet shows Connecting at once as it carries on.
  mutating func pause() {
    if let wasIn = watched {
      retry(from: wasIn)
    } else {
      again()
    }
  }

  /// A session reported it is in, with what it shows. Control the person had comes back once its picture draws, unless
  /// the Mac no longer allows it.
  ///
  /// - Parameter watching: What it shows.
  /// - Returns: What to ask of the window, if anything, and whether to say the Mac's clipboard, or the files copied
  ///   there, can't be read.
  mutating func connected(_ watching: Watching) -> (ask: DisplayAsk?, notes: (clipboard: Bool, files: Bool)) {
    let before = watched
    var ask: DisplayAsk?
    // The display the person chose, while it is there and not yet shown: nothing else is asked for over it meanwhile,
    // such as an earlier choice confirmed late.
    let awaited = chosenDisplay.flatMap { id in
      watching.display?.id == id ? nil : watching.displays.first { $0.id == id }
    }
    if let awaited {
      // Asked for once by this session, which starts on the Mac's first; then waited for.
      if requested != awaited.id {
        requested = awaited.id
        ask = DisplayAsk(display: awaited, newSession: true, actualSize: false)
      }
    } else if let display = watching.display, display != before?.display || before == nil {
      // A new session, as after a reconnect, needs the size even when the window's is unchanged.
      requested = display.id
      ask = DisplayAsk(display: display, newSession: before?.display == nil, actualSize: scale == .actual)
    }
    let clipboardNote = watching.clipboardNotAllowed && before?.clipboardNotAllowed != true
    let filesNote = watching.filesUnreadable && before?.filesUnreadable != true
    phase = .connected(watching)
    if watching.pictureShown {
      onStage = true
    }
    if watching.pictureShown, let paused {
      mode = paused.mode
      self.paused = nil
    }
    if watching.control != .allowed {
      mode = .watching
    }
    return (ask, (clipboardNote, filesNote))
  }

  /// The visit ended by itself: nothing stays paused, and the person watches.
  ///
  /// - Parameter ending: Why.
  mutating func end(_ ending: ViewerEnding) {
    onStage = false
    paused = nil
    phase = .ended(ending)
    mode = .watching
  }

  /// The person opens the same Mac again after the visit ended: it shows Connecting at once, with nothing of the
  /// ending left, and watching, so nothing copied there is written here until control is taken again.
  mutating func again() {
    onStage = false
    phase = .connecting
    connectingShown = true
    reconnectingShown = false
    stillWaiting = false
    pairAgainFailed = nil
    paused = nil
    mode = .watching
    tookControl = false
  }

  /// Whether text copied on the other Mac is written here: only from a visit in which the person took control, this
  /// one, or the one just left while its last copy may still arrive. One only watched never writes here.
  ///
  /// - Parameters:
  ///   - current: Whether the copy came from this visit.
  ///   - justLeft: Whether it came from the visit just left, in which the person took control.
  /// - Returns: Whether to write it.
  func writesCopy(current: Bool, justLeft: Bool) -> Bool {
    current && tookControl || justLeft
  }
}
