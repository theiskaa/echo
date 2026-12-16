import EchoLink
import EchoUI
import EchoViewer
import EchoWire

/// What a visit's sessions change in it: what each reports, the picture a drop pauses, the display and the mode the
/// person chose, and what a session left behind may still write here.
extension VisitState {
  /// What a session's report asks of the window, beside drawing the visit again.
  struct Heard {
    /// What to ask of the window for the display shown, if anything.
    var ask: DisplayAsk?
    /// Whether to say the Mac's clipboard can't be read.
    var clipboardUnread = false
    /// Whether to say the files copied on the Mac can't be read.
    var filesUnread = false
    /// The count to the visit's first picture, as it drew.
    var firstPicture: FirstPicture?
    /// The Mac's ``ListedMac/choiceID``, as its first picture took the card.
    var cameOnStage: String?
    /// Whether the visit learned which paired Mac it is, so the paired Macs are read again.
    var learned = false
    /// Whether to say the person at the Mac is asked about sound, as they just began to be.
    var soundAsked = false
    /// Whether to say the person at the Mac didn't allow sound, as they just answered no.
    var soundRefused = false
  }

  /// A session reported where it has got to.
  ///
  /// - Parameter update: What it reported.
  /// - Returns: What that asks of the window; nil when nothing changed, as a session connecting again leaves the
  ///   paused picture be, or a session still reporting after its visit ended, which stays ended until opened again.
  mutating func heard(_ update: ViewerState) -> Heard? {
    if case .ended = phase {
      return nil
    }
    var heard = Heard()
    switch update {
    case .connecting:
      if case .reconnecting = phase {
        return nil
      }
      phase = .connecting
    case .comparing(let code):
      phase = .waiting(code, matched: false)
    case .asking:
      phase = .waiting(nil, matched: true)
    case .connected(let watching):
      let soundBefore = watched?.sound
      heard.soundAsked = watching.sound == .asking && soundBefore != .asking
      heard.soundRefused = watching.sound == .denied && soundBefore == .asking
      heard.learned = letIn(watching)
      heard.firstPicture = pass(watching)
      let wasOnStage = onStage
      let (ask, notes) = connected(watching)
      heard.ask = ask
      heard.clipboardUnread = notes.clipboard
      heard.filesUnread = notes.files
      heard.cameOnStage = onStage && !wasOnStage ? opened?.choiceID : nil
    }
    return heard
  }

  // The marks the Mac's session shows it reached are passed. Returns the count once the picture drew, which ends it.
  private mutating func pass(_ watching: Watching) -> FirstPicture? {
    guard var counted = first else {
      return nil
    }
    let now = counted.since()
    counted.picture.dialled(over: watching.interface)
    counted.picture.pass(.letIn, at: now)
    if watching.stream != nil {
      counted.picture.pass(.streamStarted, at: now)
    }
    if watching.pictureShown {
      counted.picture.pass(.pictureDrawn, at: now)
    }
    first = counted.picture.isDrawn ? nil : counted
    return counted.picture.isDrawn ? counted.picture : nil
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
  /// paused stays given back. Taking control gives this visit the clipboard: the last copy of a visit left before it is
  /// no longer waited on.
  ///
  /// - Parameter next: Watching or controlling.
  mutating func choose(_ next: ViewerMode) {
    if next != chosen {
      switches += 1
    }
    mode = next
    if next == .controlling {
      tookControl = true
      if leaving != opened?.serial {
        leaving = nil
      }
    } else {
      paused?.mode = .watching
    }
  }

  /// The person chose one of the Mac's displays: it is asked for now, and again after a reconnect. It is chosen by
  /// its id, as the list it was chosen from may be the paused picture's, which a new session may order otherwise or
  /// not have listed yet.
  ///
  /// - Parameter id: The display's id.
  /// - Returns: What to ask of the window, or nil when there is no such display.
  mutating func choose(display id: UInt32) -> DisplayAsk? {
    let listed = watched?.displays.first { $0.id == id } ?? paused?.picture.displays.first { $0.id == id }
    guard let chosen = listed else {
      return nil
    }
    // Another display than the one showing, or any while a switch is on its way: input waits for a start that answers
    // it (``DisplaySwitch``), after whatever of the switch before already went out.
    if let watching = watched {
      let pending = displaySwitch.flatMap { $0.answered(by: sessionStarts) ? nil : $0 }
      if pending != nil || watching.stream?.display != chosen.id {
        displaySwitch = DisplaySwitch(to: chosen.id, toldAt: pending?.toldAt)
      }
    }
    chosenDisplay = chosen.id
    requested = chosen.id
    endSwitch()
    return DisplayAsk(display: chosen, newSession: firstAsk(), actualSize: scale == .actual)
  }

  /// A new session starts, on the Mac's first display: nothing has been asked of it yet.
  mutating func startSession() {
    requested = nil
    displaySwitch = nil
    freshSession = true
  }

  /// A viewport went out to the Mac: a display switch under way waits for a start after it.
  mutating func toldViewport() {
    let starts = sessionStarts
    displaySwitch?.told(after: starts)
  }

  // How many pictures the session's Mac has said it started: none while the picture is still the session before's.
  private var sessionStarts: Int {
    isReconnecting ? .zero : watched?.starts ?? .zero
  }

  // A display switch is over once the Mac's start answers it, or once it is back on the display shown and drawn with
  // nothing of it gone out.
  private mutating func endSwitch() {
    guard let displaySwitch, case .connected(let watching) = phase else {
      return
    }
    let started = watching.stream?.display
    if displaySwitch.isOver(starts: watching.starts, started: started, drawn: watching.drawnDisplay) {
      self.displaySwitch = nil
    }
  }

  // Whether an ask is the session's first, which says so once.
  private mutating func firstAsk() -> Bool {
    defer {
      freshSession = false
    }
    return freshSession
  }

  // Whether the picture is still the one the session before showed, the new session having said nothing yet.
  private var isReconnecting: Bool {
    guard case .reconnecting = phase else {
      return false
    }
    return true
  }

  /// A session gives way to the next, or to none: what its link carried is kept, so the visit's count goes on.
  ///
  /// - Parameter tally: What counts its link, if it had one.
  mutating func sessionGaveWay(_ tally: LinkTally?) {
    if let tally {
      earlier.append(tally)
    }
  }

  /// What the visit's links have carried both ways: its sessions' before the one now, and that one's so far.
  ///
  /// - Parameter now: What the session now has carried.
  /// - Returns: The sum.
  func carried(with now: DataCount?) -> DataCount {
    earlier.reduce(now ?? .zero) { $0 + $1.carried }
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
        freshSession = false
        ask = DisplayAsk(display: awaited, newSession: true, actualSize: false)
      }
    } else if let display = watching.display,
      display != before?.display || before == nil || requested.map({ $0 != display.id }) == true
    {
      // A new session, as after a reconnect, needs the size even when the window's is unchanged; and the display a
      // session goes on showing is asked for again where another was asked for and went before it was shown.
      requested = display.id
      displaySwitch?.display = display.id
      let fresh = firstAsk()
      ask = DisplayAsk(display: display, newSession: fresh || before?.display == nil, actualSize: scale == .actual)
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
    endSwitch()
    return (ask, (clipboardNote, filesNote))
  }

  /// Whether what a session copied on the other Mac is written here: only from the visit under way, or the one just
  /// left while its last copy may still arrive.
  ///
  /// - Parameter serial: The serial the session began under.
  /// - Returns: Whether to write it.
  func writesCopy(from serial: Int) -> Bool {
    writesCopy(current: isCurrent(serial), justLeft: leaving == serial)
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
