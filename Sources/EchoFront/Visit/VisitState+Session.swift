import EchoLink
import EchoModel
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
    /// Whether a session just got in, or the visit learned which paired Mac it is, so the paired Macs are read again
    /// and the Mac counts as answering.
    var gotIn = false
    /// Whether control was taken as the first picture came, as the Mac was opened to be controlled.
    var tookControl = false
    /// Whether to say the person at the Mac is asked about sound, as they just began to be.
    var soundAsked = false
    /// Whether to say the person at the Mac didn't allow sound, as they just answered no.
    var soundRefused = false
    /// Whether to ask for the picture again, as the Try Again under a stopped one does, as the Mac's lid just opened or
    /// it unlocked.
    var askPictureAgain = false
  }

  /// A session reported where it has got to.
  ///
  /// - Parameters:
  ///   - update: What it reported.
  ///   - keptDisplays: The display each Mac always opens on, by the Mac's ``ListedMac/choiceID``.
  /// - Returns: What that asks of the window; nil when nothing changed, as a session connecting again leaves the
  ///   paused picture be, or a session still reporting after its visit ended, which stays ended until opened again.
  mutating func heard(_ update: ViewerState, keptDisplays: [String: KeptDisplay] = [:]) -> Heard? {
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
      heard.askPictureAgain = pictureMayBeBack(from: watched, to: watching)
      heard.soundAsked = watching.sound == .asking && soundBefore != .asking
      heard.soundRefused = watching.sound == .denied && soundBefore == .asking
      let wasIn = if case .connected = phase { true } else { false }
      heard.gotIn = letIn(watching) || !wasIn
      gotInto = opened?.key ?? gotInto
      heard.firstPicture = pass(watching)
      let wasOnStage = onStage
      // A Mac waking up may list its displays one by one, so the kept one is looked for until the visit's first picture
      // draws. After that it would take the picture from under the person.
      if !onStage, let mac = opened?.choiceID, let kept = keptDisplays[mac]?.find(in: watching.displays) {
        keptDisplay = kept.id
      }
      let (ask, notes) = connected(watching)
      heard.ask = ask
      heard.clipboardUnread = notes.clipboard
      heard.filesUnread = notes.files
      if onStage, !wasOnStage {
        heard.cameOnStage = opened?.choiceID
        // Only now, and only where the Mac allows it now, never later.
        if opensControlled, watching.control == .allowed {
          // Control the person asked for as they opened the Mac is a switch of theirs, and felt as one.
          if lastChosen == .controlling {
            choose(.controlling)
          } else {
            comeControlled()
          }
          heard.tookControl = true
        }
      }
    }
    return heard
  }

  // A Mac whose lid closed turned its display off, which stopped its picture, and nothing there starts it again: the
  // window asks once the lid opens, and again as the Mac unlocks, as its display may not have been on yet at the first;
  // one that comes while the picture is asked for already is owed until a picture draws, and asked if that one stops.
  private mutating func pictureMayBeBack(from before: Watching?, to watching: Watching) -> Bool {
    let opened = before?.lidClosed == true && !watching.lidClosed
    let unlocked = before?.locked == true && !watching.locked
    if watching.retrying, pictureAsk == nil {
      pictureAsk = PictureAsk(over: before?.drawnGeneration ?? watching.drawnGeneration)
    }
    if let asked = pictureAsk, watching.drawnGeneration != asked.over {
      pictureAsk = nil
    }
    if opened || unlocked {
      pictureAsk?.isOwed = true
    }
    guard watching.pictureProblem == .pictureFailed else {
      return false
    }
    defer {
      pictureAsk = nil
    }
    return opened || unlocked || pictureAsk?.isOwed == true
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

  /// Whether nobody answers in the visit now, and hasn't for as long as the window takes to say Reconnecting over the
  /// picture: its link went silent, or dropped and is tried again. A shorter silence is most often over at once, a
  /// paused visit asks nobody, and one just back from it hasn't had time for an answer.
  var isSilent: Bool {
    guard reconnectingShown else {
      return false
    }
    return switch phase {
    case .connected(let watching): watching.silent
    case .reconnecting: runs
    default: false
    }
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
  /// - Parameters:
  ///   - next: Watching or controlling.
  ///   - reason: What Echo takes control for, which makes it no choice of the person's for the visit tried again; nil
  ///     where they chose it.
  mutating func choose(_ next: ViewerMode, for reason: TakeReason? = nil) {
    if next != chosen {
      switches += 1
    }
    mode = next
    if reason == nil {
      lastChosen = next
    }
    takenFor = reason
    cameControlled = false
    if next == .controlling {
      takeClipboard()
    } else {
      paused?.mode = .watching
    }
  }

  /// Control comes with the visit's first picture, as Settings' Start in Control says. Nobody's hand switched to
  /// it then, so it counts as no switch of the person's, and it stands as it came until they choose Watch or Control
  /// themselves.
  mutating func comeControlled() {
    mode = .controlling
    cameControlled = true
    takeClipboard()
  }

  // Control gives this visit the clipboard: the last copy of a visit left before it is no longer waited on.
  private mutating func takeClipboard() {
    tookControl = true
    if leaving != opened?.opening {
      leaving = nil
    }
  }

  /// One of the Mac's displays by its id, as the list it was chosen from may be the paused picture's, which a new
  /// session may order otherwise or not have listed yet.
  ///
  /// - Parameter id: The display's id.
  /// - Returns: The display, or nil when there is no such one.
  func display(_ id: UInt32) -> DisplayInfo? {
    watched?.displays.first { $0.id == id } ?? paused?.picture.displays.first { $0.id == id }
  }

  /// The person chose one of the Mac's displays: it is asked for now, and again after a reconnect.
  ///
  /// - Parameter id: The display's id.
  /// - Returns: What to ask of the window, or nil when there is no such display.
  mutating func choose(display id: UInt32) -> DisplayAsk? {
    guard let chosen = self.display(id) else {
      return nil
    }
    // Another display than the one showing, or any while a switch is on its way: input waits for a start that answers
    // it (``DisplaySwitch``), after whatever of the switch before already went out.
    if let watching = watched, pendingSwitch != nil || watching.stream?.display != chosen.id {
      switchDisplay(to: chosen.id)
      displaySwitches += 1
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
    pictureAsk = nil
  }

  /// The displays the Mac listed last, for a session that carries on a paused picture; none on a first connect.
  var displaysBefore: [DisplayInfo] {
    isReconnecting ? watched?.displays ?? [] : []
  }

  /// The session's Mac's last start: none while the picture is still the session before's.
  var sessionStart: StreamStarted? {
    isReconnecting ? nil : watched?.stream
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
    // What a later session said of the lock and the lid stands over it, so an old desktop never shows over either.
    var picture = paused?.picture ?? wasIn
    picture.locked = picture.locked || wasIn.locked
    picture.lidClosed = picture.lidClosed || wasIn.lidClosed
    // And what it said of its displays, so the next session asks for its first as it is now.
    if !wasIn.displays.isEmpty {
      picture.displays = wasIn.displays
    }
    // Leave to unlock was the session's that ended: the next one says again whether it stands.
    picture.mayUnlock = false
    paused = (picture, paused?.mode ?? mode)
    phase = .reconnecting(picture)
    mode = .watching
    unlockTry = .ready
    pictureAsk = nil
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
    // The display the person chose, or without it the one the Mac always opens on, while it is there and not yet shown,
    // or else the one a switch on its way waits for in its place, while it is there: nothing else is asked for over it
    // meanwhile, such as an earlier choice confirmed late, or the display of a start the Mac has since gone on from.
    let pending = displaySwitch.flatMap { $0.settled(by: watching.stream) ? nil : $0.display }
    let listed = [chosenDisplay, keptDisplay, pending].compactMap { id in watching.displays.first { $0.id == id } }
    let awaited = listed.first.flatMap { watching.display == $0 ? nil : $0 }
    if let awaited {
      // Asked for once by this session, which starts on the Mac's first; then waited for.
      if requested != awaited.id {
        request(awaited.id)
        freshSession = false
        ask = DisplayAsk(display: awaited, newSession: true, actualSize: false)
      }
    } else if let display = watching.display,
      display != before?.display || requested != display.id
    {
      // A new session, as after a reconnect, needs the size even when the window's is unchanged; and the display a
      // session goes on showing is asked for again where another was asked for and went before it was shown.
      request(display.id)
      let fresh = firstAsk()
      ask = DisplayAsk(display: display, newSession: fresh || before?.display == nil, actualSize: scale == .actual)
    }
    let clipboardNote = watching.clipboardNotAllowed && before?.clipboardNotAllowed != true
    let filesNote = watching.filesUnreadable && before?.filesUnreadable != true
    phase = .connected(watching)
    // A try belongs to the lock screen it was made at: once that goes, leave to unlock it does, or the lid closes, it
    // is over.
    if !watching.unlockable || watching.lidClosed {
      unlockTry = .ready
    }
    if watching.pictureShown {
      onStage = true
    }
    if watching.pictureShown, watching.display != nil, let paused {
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
  /// - Parameter opening: The opening of the visit the session was of.
  /// - Returns: Whether to write it.
  func writesCopy(from opening: Int) -> Bool {
    writesCopy(current: opened?.opening == opening, justLeft: leaving == opening)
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
